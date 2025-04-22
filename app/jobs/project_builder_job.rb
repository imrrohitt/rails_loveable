# app/jobs/project_builder_job.rb
require "openai"
require "fileutils"
require "zip"
require "timeout"
require 'net/http'
require 'uri'
require 'json'

class ProjectBuilderJob < ApplicationJob
  queue_as :default
  TIMEOUT = 300 # 5 minutes timeout

  def perform(project_id)
    project = Project.find(project_id)
    project.update!(status: "building")

    begin
      Timeout.timeout(TIMEOUT) do
        build_project(project)
      end
    rescue Timeout::Error
      handle_timeout(project)
    rescue => e
      handle_error(project, e)
    end
  end

  private

  def build_project(project)
    # ── 1) Generate Rails template.rb via OpenAI ──
    template_content = generate_template_via_http(project)
    return if project.reload.status.start_with?('error')

    # ── 2) Prepare directory and write template ──
    base_dir = prepare_directory(project, template_content)
    return if project.reload.status.start_with?('error')

    # ── 3) Scaffold the new Rails app ──
    scaffold_app(project, base_dir)
    return if project.reload.status.start_with?('error')

    # ── 4) Install gems ──
    install_gems(project, base_dir)
    return if project.reload.status.start_with?('error')

    # ── 5) Launch for live preview ──
    launch_preview(project, base_dir)
    return if project.reload.status.start_with?('error')

    # ── 6) Zip up the generated app ──
    create_zip(project, base_dir)
    return if project.reload.status.start_with?('error')

    # ── 7) Mark project ready ──
    project.update!(status: "ready")
  end

  def generate_template_via_http(project)
    uri = URI("https://api.openai.com/v1/chat/completions")
    req = Net::HTTP::Post.new(uri)
    req["Authorization"] = ""
    req["Content-Type"] = "application/json"

    req.body = {
      model: "gpt-4o",
      messages: [
        {
          role: "system",
          content: "You are a Rails app generator. Return a valid Rails application template (template.rb) for the given prompt."
        },
        {
          role: "user",
          content: project.prompt
        }
      ]
    }.to_json

    response = Net::HTTP.start(uri.hostname, uri.port, use_ssl: true) do |http|
      http.request(req)
    end

    case response
    when Net::HTTPSuccess
      JSON.parse(response.body)
          .dig("choices", 0, "message", "content")
    else
      project.update!(
        status: "error: OpenAI API HTTP error: #{response.code} #{response.message}"
      )
      nil
    end
  end

  def prepare_directory(project, template_content)
    return nil unless template_content

    # Create a temporary directory outside the Rails app
    temp_dir = Rails.root.join("tmp", "generated_apps", project.slug)
    base_dir = temp_dir.join("app")
    
    begin
      FileUtils.rm_rf(temp_dir)
      FileUtils.mkdir_p(base_dir)
      template_path = base_dir.join("template.rb")
      File.write(template_path, template_content)
      base_dir
    rescue => e
      project.update!(status: "error: Failed to prepare directory: #{e.message}")
      nil
    end
  end

  def scaffold_app(project, base_dir)
    return unless base_dir

    # Change to a temporary directory outside the Rails app
    temp_dir = Rails.root.join("tmp", "generated_apps", project.slug)
    app_name = "app"
    
    # Create a new directory for the Rails app
    app_dir = temp_dir.join(app_name)
    FileUtils.rm_rf(app_dir) if File.directory?(app_dir)
    
    # Change to the parent directory of the temp directory
    Dir.chdir(temp_dir.parent) do
      # Generate the new Rails app with output capture
      output = []
      status = Open3.popen3("rails new #{app_name} --skip-bundle -m #{base_dir.join('template.rb')}") do |stdin, stdout, stderr, wait_thr|
        stdin.close
        output << stdout.read
        output << stderr.read
        wait_thr.value
      end

      unless status.success?
        error_message = "Failed to scaffold Rails app. Output: #{output.join("\n")}"
        Rails.logger.error(error_message)
        project.update!(status: "error: #{error_message}")
        return
      end
    end
  end

  def install_gems(project, base_dir)
    return unless base_dir
    app_dir = base_dir.parent.join("app")
    
    Dir.chdir(app_dir) do
      output = []
      status = Open3.popen3("bundle install --quiet") do |stdin, stdout, stderr, wait_thr|
        stdin.close
        output << stdout.read
        output << stderr.read
        wait_thr.value
      end

      unless status.success?
        error_message = "Failed to install gems. Output: #{output.join("\n")}"
        Rails.logger.error(error_message)
        project.update!(status: "error: #{error_message}")
        return
      end
    end
  end

  def launch_preview(project, base_dir)
    return unless base_dir
    app_dir = base_dir.parent.join("app")
    port = 30_000 + rand(1000)
    project.update!(directory: app_dir.to_s, preview_port: port)
    
    # Start the Rails server in the background
    pid = spawn("rails server -p #{port}", chdir: app_dir, out: "/dev/null", err: "/dev/null")
    Process.detach(pid) # Detach the process so it doesn't become a zombie
  end

  def create_zip(project, base_dir)
    return unless base_dir
    app_dir = base_dir.parent.join("app")
    zip_path = Rails.root.join("generated_apps", "#{project.slug}.zip")
    
    begin
      # Ensure the generated_apps directory exists
      FileUtils.mkdir_p(File.dirname(zip_path))
      
      Zip::File.open(zip_path, Zip::File::CREATE) do |zipfile|
        Dir[app_dir.join("**", "*")].each do |file|
          next if File.directory?(file)
          zipfile.add(file.sub("#{app_dir}/", ""), file)
        end
      end
      project.update!(zip_path: zip_path.to_s)
    rescue => e
      error_message = "Failed to create zip file: #{e.message}"
      Rails.logger.error(error_message)
      project.update!(status: "error: #{error_message}")
    end
  end

  def handle_timeout(project)
    project.update!(status: "error: Build timed out after #{TIMEOUT} seconds")
    cleanup(project)
  end

  def handle_error(project, error)
    Rails.logger.error("Project build error: #{error.message}\n#{error.backtrace.join("\n")}")
    project.update!(status: "error: #{error.message}")
    cleanup(project)
  end

  def cleanup(project)
    return unless project.directory.present?
    begin
      # Clean up the temporary directory
      temp_dir = Rails.root.join("tmp", "generated_apps", project.slug)
      FileUtils.rm_rf(temp_dir) if File.directory?(temp_dir)
      
      # Clean up the zip file if it exists
      FileUtils.rm_f(project.zip_path) if project.zip_path.present?
    rescue => e
      Rails.logger.error("Cleanup error: #{e.message}")
    end
  end
end

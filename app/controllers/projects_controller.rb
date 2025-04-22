class ProjectsController < ApplicationController
    before_action :find_project, only: [:show, :download, :file, :files, :destroy, :status]
  
    def new
      @project = Project.new
    end
  
    def create
      @project = Project.new(project_params)
      @project.status = "pending"
      @project.slug = SecureRandom.hex(3)
  
      if @project.save
        ProjectBuilderJob.perform_later(@project.id)
        redirect_to project_path(@project.slug), notice: "Project is being generated..."
      else
        render :new, status: :unprocessable_entity
      end
    end
  
    def show
      @project = Project.find_by(slug: params[:slug])
      unless @project
        redirect_to root_path, alert: "Project not found"
        return
      end
    end
  
    def status
      render json: { status: @project.status }
    end
  
    def download
      if @project.zip_path.present? && File.exist?(@project.zip_path)
        send_file @project.zip_path, filename: "#{@project.slug}.zip"
      else
        redirect_to project_path(@project.slug), alert: "Project not ready for download"
      end
    end
  
    def files
      if @project.directory.present?
        @files = Dir.glob(File.join(@project.directory, "**", "*"))
                    .select { |f| File.file?(f) }
                    .map { |f| f.sub(@project.directory + "/", "") }
      else
        @files = []
      end
    end
  
    def file
      if @project.directory.present?
        file_path = File.join(@project.directory, params[:path])
        if File.exist?(file_path)
          render plain: File.read(file_path)
        else
          render plain: "File not found", status: :not_found
        end
      else
        render plain: "Project not ready", status: :not_found
      end
    end
  
    def destroy
      if @project.destroy
        redirect_to root_path, notice: "Project deleted successfully"
      else
        redirect_to project_path(@project.slug), alert: "Failed to delete project"
      end
    end
  
    private
  
    def project_params
      params.require(:project).permit(:prompt)
    end
  
    def find_project
      @project = Project.find_by(slug: params[:slug])
      unless @project
        redirect_to root_path, alert: "Project not found"
      end
    end
end
  
  
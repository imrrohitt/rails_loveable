Certainly! Below is a simple Rails application template (`template.rb`) that you can use to generate a new Rails app. It sets up a basic Rails application with some common configurations like PostgreSQL as the database, RSpec for testing, and includes a few useful gems.

```ruby
# template.rb

# Set the Ruby version and create the Gemfile
create_file '.ruby-version', 'ruby-2.7.2'

# Use PostgreSQL for Active Record
gsub_file('Gemfile', /gem 'sqlite3'/, "gem 'pg'")

# Add additional useful gems
gem_group :development, :test do
  gem 'rspec-rails', '~> 5.0.0'
  gem 'factory_bot_rails'
  gem 'pry'
end

gem_group :development do
  gem 'better_errors'
  gem 'binding_of_caller'
end

gem_group :test do
  gem 'capybara'
  gem 'selenium-webdriver'
end

# Run bundle install
after_bundle do
  # Initialize RSpec
  generate 'rspec:install'

  # Set up the database
  rails_command 'db:create'

  # Set up Git repository
  git :init
  git add: '.'
  git commit: "-m 'Initial commit: Set up new Rails app with RSpec and PostgreSQL.'"

  # Output instructions to the console
  say <<~EOS, :green
    ============================================================================
    Your new Rails application has been successfully created!

    Next Steps:
    1. Update your database configuration in config/database.yml as needed.
    2. Run 'rails server' to start the application.
    3. Start building your awesome application!

    Happy coding!
    ============================================================================
  EOS
end
```

To create a new Rails application using this template, save the above content to a file named `template.rb` and then run the following command:

```bash
rails new my_app -m template.rb
```

Replace `my_app` with your desired application name. This command will generate a new Rails application with the specified configurations and gems. Make sure you have the necessary dependencies installed on your system, such as PostgreSQL.
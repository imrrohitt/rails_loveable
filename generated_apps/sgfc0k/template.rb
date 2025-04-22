Certainly! Below is a simple Rails application template to set up a basic blog application. This template will add some gems and generate necessary models and controllers for posts and comments.

```ruby
# template.rb

# Add necessary gems
gem 'bootstrap', '~> 5.1'
gem 'simple_form', '~> 5.1'
gem_group :development, :test do
  gem 'pry-rails'
end

after_bundle do
  # Install Bootstrap
  generate 'simple_form:install', '--bootstrap'

  # Create Post and Comment models
  generate :model, 'Post', 'title:string', 'body:text'
  generate :model, 'Comment', 'post:references', 'body:text'

  # Migrate the database
  rails_command 'db:migrate'

  # Create PostsController and corresponding views
  generate :controller, 'Posts', 'index', 'show', 'new', 'edit'

  # Create CommentsController and corresponding views
  generate :controller, 'Comments', 'create', 'destroy'

  # Add routes
  route "resources :posts do\n    resources :comments, only: [:create, :destroy]\n  end"

  # Generate home controller for the root route
  generate :controller, 'Home', 'index'
  
  # Set the root route
  route "root to: 'home#index'"

  # Add basic styling
  inject_into_file 'app/assets/stylesheets/application.css', before: '*/' do <<-CSS
@import 'bootstrap';
CSS
  end

  # Print a message to remind user to create views
  say "Template successfully applied! Don't forget to customize your views and add basic styling."
end
```

### How to Use:

1. Save the template above as `template.rb`.
2. Run the Rails application generator with this template by executing the following command:

   ```sh
   rails new blog_app -m template.rb
   ```

This will set up a new Rails blog application with basic models for posts and comments, controllers, and some initial routes. Be sure to add your custom views and any additional styles or functionality needed for your blog application.
# config/initializers/delayed_job_config.rb

# Create log directory if it doesn't exist
FileUtils.mkdir_p(Rails.root.join('log'))

# Configure Delayed::Job
Delayed::Worker.destroy_failed_jobs = false
Delayed::Worker.sleep_delay = 5
Delayed::Worker.max_attempts = 3
Delayed::Worker.max_run_time = 5.minutes
Delayed::Worker.read_ahead = 10
Delayed::Worker.default_queue_name = 'default'
Delayed::Worker.delay_jobs = !Rails.env.test?
Delayed::Worker.raise_signal_exceptions = :term
Delayed::Worker.logger = Logger.new(Rails.root.join('log', 'delayed_job.log'))
Delayed::Worker.logger.level = Logger::DEBUG

# Remove any existing jobs that might be stuck
Delayed::Job.delete_all if Rails.env.development? 
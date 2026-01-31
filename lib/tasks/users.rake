namespace :users do
  desc "Create a new user"
  task :create, [:email, :password, :role, :time_zone] => :environment do |_, args|
    email = args[:email]
    password = args[:password]
    role = args[:role] || "read_only"
    time_zone = args[:time_zone] || "Etc/UTC"

    unless email && password
      puts "Usage: rake users:create[email,password,role,time_zone]"
      puts "  Example: rake users:create[admin@example.com,password,admin,America/New_York]"
      exit 1
    end

    if !User::ROLES.include?(role)
      puts "Invalid role: #{role}. Must be one of #{User::ROLES.join(", ")}"
      exit 1
    end

    if User.exists?(email:)
      puts "User with email #{email} already exists."
      exit 1
    end

    user = User.new(email:, password:, password_confirmation: password, role:, time_zone:)
    if user.save
      puts "Successfully created user: #{user.email} with role #{user.role}"
    else
      puts "Failed to create user: #{user.errors.full_messages.join(", ")}"
      exit 1
    end
  end
end
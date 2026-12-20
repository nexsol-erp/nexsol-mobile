# Switches the Runner target (Release config only) to manual signing for CI.
# Only touches Runner so CocoaPods targets keep their own settings.
# Usage: ruby ios_manual_signing.rb <path/to/Runner.xcodeproj> <TEAM_ID> <PROFILE_NAME>
require 'xcodeproj'

project_path, team_id, profile_name = ARGV
abort 'usage: ios_manual_signing.rb PROJECT TEAM_ID PROFILE_NAME' unless profile_name

project = Xcodeproj::Project.open(project_path)
runner = project.targets.find { |t| t.name == 'Runner' } or abort 'Runner target not found'

runner.build_configurations.select { |c| c.name == 'Release' }.each do |config|
  s = config.build_settings
  s['CODE_SIGN_STYLE'] = 'Manual'
  s['DEVELOPMENT_TEAM'] = team_id
  s['CODE_SIGN_IDENTITY'] = 'Apple Distribution'
  s['CODE_SIGN_IDENTITY[sdk=iphoneos*]'] = 'Apple Distribution'
  s['PROVISIONING_PROFILE_SPECIFIER'] = profile_name
end

project.save
puts "Runner/Release -> manual signing (team #{team_id}, profile '#{profile_name}')"

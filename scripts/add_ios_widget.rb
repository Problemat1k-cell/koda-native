#!/usr/bin/env ruby
# Adds native SwiftUI WidgetKit Extension (`KodaWidgetExtension.appex`) cleanly into ios/Runner.xcodeproj
require 'xcodeproj'

project_path = 'ios/Runner.xcodeproj'
abort("[add_ios_widget] Missing #{project_path}") unless File.exist?(project_path)

project = Xcodeproj::Project.open(project_path)
runner_target = project.targets.find { |t| t.name == 'Runner' }
abort('[add_ios_widget] Runner target not found') unless runner_target

# 1. Configure Runner entitlements (App Group: group.com.koda.player)
runner_group = project.main_group.find_subpath('Runner', true)
runner_ent_ref = runner_group.files.find { |f| f.path == 'Runner.entitlements' } ||
                 runner_group.new_file('Runner.entitlements')

runner_target.build_configurations.each do |cfg|
  cfg.build_settings['CODE_SIGN_ENTITLEMENTS'] = 'Runner/Runner.entitlements'
  cfg.build_settings['MARKETING_VERSION'] = '5.9.1'
  cfg.build_settings['CURRENT_PROJECT_VERSION'] = '591'
end

# 2. Reuse or create KodaWidgetExtension app_extension target
widget_name = 'KodaWidgetExtension'
widget_target = project.targets.find { |t| t.name == widget_name }
unless widget_target
  widget_target = project.new_target(:app_extension, widget_name, :ios, '16.2')
end

# 3. Create KodaWidget PBXGroup and attach Swift source + Info.plist + Entitlements
widget_group = project.main_group.find_subpath('KodaWidget', true)
widget_group.set_source_tree('<group>')
widget_group.set_path('KodaWidget')

swift_ref = widget_group.files.find { |f| f.path == 'KodaWidget.swift' } ||
            widget_group.new_file('KodaWidget.swift')
attrs_ref = widget_group.files.find { |f| f.path == 'KodaLiveActivityAttributes.swift' } ||
            widget_group.new_file('KodaLiveActivityAttributes.swift')
plist_ref = widget_group.files.find { |f| f.path == 'Info.plist' } ||
            widget_group.new_file('Info.plist')
ent_ref   = widget_group.files.find { |f| f.path == 'KodaWidget.entitlements' } ||
            widget_group.new_file('KodaWidget.entitlements')

[swift_ref, attrs_ref].each do |ref|
  unless widget_target.source_build_phase.files_references.include?(ref)
    widget_target.add_file_references([ref])
  end
end
unless runner_target.source_build_phase.files_references.include?(attrs_ref)
  runner_target.add_file_references([attrs_ref])
end

# 4. Configure WidgetKit Extension build settings (compatible with Xcode 16 & Xcode 26!)
widget_target.build_configurations.each do |cfg|
  bs = cfg.build_settings
  bs['PRODUCT_BUNDLE_IDENTIFIER'] = 'com.koda.player.KodaWidget'
  bs['PRODUCT_NAME'] = '$(TARGET_NAME)'
  bs['INFOPLIST_FILE'] = 'KodaWidget/Info.plist'
  bs['CODE_SIGN_ENTITLEMENTS'] = 'KodaWidget/KodaWidget.entitlements'
  bs['IPHONEOS_DEPLOYMENT_TARGET'] = '16.2'
  bs['SWIFT_VERSION'] = '5.0'
  bs['TARGETED_DEVICE_FAMILY'] = '1,2'
  bs['SKIP_INSTALL'] = 'YES'
  bs['APPLICATION_EXTENSION_API_ONLY'] = 'YES'
  bs['GENERATE_INFOPLIST_FILE'] = 'NO'
  bs['MARKETING_VERSION'] = '5.9.1'
  bs['CURRENT_PROJECT_VERSION'] = '591'
  bs['CLANG_ENABLE_MODULES'] = 'YES'
  bs['SWIFT_EMIT_LOC_STRINGS'] = 'NO'
  bs['LD_RUNPATH_SEARCH_PATHS'] = [
    '$(inherited)',
    '@executable_path/Frameworks',
    '@executable_path/../../Frameworks'
  ]
  bs['CODE_SIGN_STYLE'] = 'Automatic'
  bs['DEVELOPMENT_TEAM'] = ''
end

# 5. Add Runner -> KodaWidgetExtension dependency
unless runner_target.dependencies.any? { |d| d.target == widget_target }
  runner_target.add_dependency(widget_target)
end

# 6. Add `Embed Foundation Extensions` phase BEFORE `Thin Binary` to prevent Xcode 15/16/26 build cycles!
embed_phase = runner_target.copy_files_build_phases.find { |p| p.name == 'Embed Foundation Extensions' }
unless embed_phase
  embed_phase = runner_target.new_copy_files_build_phase('Embed Foundation Extensions')
  embed_phase.dst_subfolder_spec = '13' # PlugIns
  embed_phase.dst_path = ''
end

unless embed_phase.files_references.include?(widget_target.product_reference)
  bf = embed_phase.add_file_reference(widget_target.product_reference)
  bf.settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }
end

thin_idx = runner_target.build_phases.index { |p| p.respond_to?(:name) && p.name == 'Thin Binary' }
embed_idx = runner_target.build_phases.index(embed_phase)
if thin_idx && embed_idx && embed_idx > thin_idx
  runner_target.build_phases.delete(embed_phase)
  runner_target.build_phases.insert(thin_idx, embed_phase)
end

project.save
puts '[add_ios_widget] Embedded KodaWidgetExtension.appex into ios/Runner.xcodeproj cleanly (before Thin Binary)!'

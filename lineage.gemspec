require_relative "lib/lineage/version"

Gem::Specification.new do |spec|
  spec.name        = "lineage"
  spec.version     = Lineage::VERSION
  spec.authors     = [ "tylercschneider" ]
  spec.email       = [ "tylercschneider@gmail.com" ]
  spec.homepage    = "https://github.com/DYB-Development/lineage"
  spec.summary     = "Shared versioning for Rails records."
  spec.description = "Lineage gives a record numbered versions that cannot change once saved, drafts kept apart from the live version, and publishing through a write-back the host app supplies."
  spec.license     = "MIT"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = spec.homepage

  spec.files = Dir.chdir(File.expand_path(__dir__)) do
    Dir["{app,config,db,lib,the_local}/**/*", "MIT-LICENSE", "Rakefile", "README.md"]
  end

  spec.add_dependency "rails", ">= 8.1.3"
  spec.add_dependency "public_code", "~> 0.2"
end

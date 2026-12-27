# frozen_string_literal: true

require 'helper'
require 'tmpdir'
require 'fluent/plugin/formatter_protobuf'

class IncludePathsTest < Test::Unit::TestCase
  setup do
    Fluent::Test.setup
  end

  test 'loads glob matches in sorted order after literal entries' do
    Dir.mktmpdir do |dir|
      %w[z.rb b_pb.rb a_pb.rb].each do |file|
        File.write(File.join(dir, file), <<~RUBY)
          File.open(File.join(__dir__, 'loaded'), 'a') { |io| io.puts File.basename(__FILE__) }
        RUBY
      end
      paths = ['google/protobuf/duration_pb', File.join(dir, 'z.rb'), File.join(dir, '*_pb.rb')]
      create_driver({ class_name: 'google.protobuf.Duration', include_paths: paths })

      assert_equal(%w[z.rb a_pb.rb b_pb.rb], File.readlines(File.join(dir, 'loaded'), chomp: true))
    end
  end

  test 'resolves relative globs from the plugin file for require_relative' do
    assert_nothing_raised do
      create_driver({ class_name: 'tutorial.AddressBook', include_paths: ['../../../test/proto/*_pb.rb'],
                      require_method: 'require_relative' })
    end
  end

  test 'reports the pattern if a glob matches no files' do
    error = assert_raise(Fluent::ConfigError) do
      create_driver({ class_name: 'tutorial.AddressBook', include_paths: ['missing/*_pb.rb'] })
    end
    assert_include(error.message, 'missing/*_pb.rb')
  end

  test 'resolves relative globs from the working directory for require' do
    Dir.chdir(File.expand_path('../proto', __dir__)) do
      assert_nothing_raised do
        create_driver({ class_name: 'tutorial.AddressBook', include_paths: ['*_pb.rb'] })
      end
    end
  end

  test 'keeps literal file names containing brackets' do
    Dir.mktmpdir do |dir|
      file = File.join(dir, 'types[1].rb')
      File.write(file, "require 'google/protobuf/duration_pb'")
      assert_nothing_raised do
        create_driver({ class_name: 'google.protobuf.Duration', include_paths: [file] })
      end
    end
  end

  private

  def create_driver(conf)
    Fluent::Test::Driver::Formatter.new(Fluent::Plugin::ProtobufFormatter).configure(conf)
  end
end

# frozen_string_literal: true

RSpec.describe "mounted QA harness contract" do
  let(:script_path) { File.expand_path("../../script/qa_visibility_scenarios.rb", __dir__) }

  it "prints the visibility scenario pass markers expected by the work plan" do
    script = File.read(script_path)

    expect(script).to include('pass_qa("anonymous")')
    expect(script).to include('pass_qa("logged_in")')
    expect(script).to include('pass_qa("search")')
    expect(script).to include('pass_qa("rss")')
    expect(script).to include('pass_qa("quote")')
    expect(script).to include('pass_qa("bypass")')
    expect(script).to include('pass_qa("comment_unlock separate_plugin_scope")')
  end
end

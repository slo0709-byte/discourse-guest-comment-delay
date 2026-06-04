# frozen_string_literal: true

RSpec.describe "CI workflow contract" do
  let(:workflow_path) { File.expand_path("../../.github/workflows/spec.yml", __dir__) }

  it "runs the standalone plugin spec suite" do
    workflow = File.read(workflow_path)

    expect(workflow).to include("ruby/setup-ruby")
    expect(workflow).to include("bundle exec rake spec")
  end
end

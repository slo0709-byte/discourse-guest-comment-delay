# frozen_string_literal: true

RSpec.describe DiscourseGuestCommentDelay do
  it "tracks request scope user only within the block" do
    marker_user = Object.new

    expect(described_class.request_scope_active?).to be(false)
    expect(described_class.request_scope_user).to be_nil

    described_class.with_request_scope(marker_user) do
      expect(described_class.request_scope_active?).to be(true)
      expect(described_class.request_scope_user).to eq(marker_user)
    end

    expect(described_class.request_scope_active?).to be(false)
    expect(described_class.request_scope_user).to be_nil
  end

  it "redacts reduce_cooked fragments only for guest-scoped hidden posts" do
    post = instance_double("Post")
    children = instance_double("Children")
    fragment = instance_double("Fragment", children: children)

    allow(described_class).to receive(:guest_hidden_post_for_user?).with(post: post, user: nil).and_return(true)
    allow(described_class).to receive(:delay_minutes_for_post).with(post: post).and_return(180)
    allow(described_class).to receive(:placeholder_html).with(delay_minutes: 180).and_return("<div>placeholder</div>")
    expect(children).to receive(:remove)
    expect(fragment).to receive(:add_child).with("<div>placeholder</div>")

    described_class.with_request_scope(nil) do
      described_class.reduce_cooked_fragment_for_guest!(fragment: fragment, post: post)
    end
  end

  it "forwards process_action positional args keyword args and block while request scope is active" do
    marker_user = Object.new
    controller_class = Class.new do
      prepend DiscourseGuestCommentDelay::RequestScopeExtension

      define_method(:current_user) { marker_user }

      def process_action(action_name, flag:, &block)
        {
          active: DiscourseGuestCommentDelay.request_scope_active?,
          user: DiscourseGuestCommentDelay.request_scope_user,
          action_name: action_name,
          flag: flag,
          block_value: block.call
        }
      end
    end

    result = controller_class.new.process_action(:show, flag: "forwarded") { "block-forwarded" }

    expect(result).to eq(
      active: true,
      user: marker_user,
      action_name: :show,
      flag: "forwarded",
      block_value: "block-forwarded"
    )
    expect(described_class.request_scope_active?).to be(false)
  end
end

# frozen_string_literal: true

RSpec.describe DiscourseGuestCommentDelay::VisibilityPolicy do
  PolicyFakeCategory = Struct.new(:custom_fields)
  PolicyFakeTopic = Struct.new(:category)
  PolicyFakePost = Struct.new(:post_number, :created_at, :topic)
  PolicyFakeScope = Struct.new(:anonymous?)
  PolicyFakeSettings = Struct.new(:guest_comment_delay_bypass_staff, :guest_comment_delay_bypass_group_names)
  PolicyFakeGroup = Struct.new(:name)
  PolicyFakeViewer = Struct.new(:staff?, :groups)
  PolicyFakeWrappedViewer = Struct.new(:user)

  let(:category) { PolicyFakeCategory.new({}) }
  let(:topic) { PolicyFakeTopic.new(category) }
  let(:guest_scope) { PolicyFakeScope.new(true) }
  let(:logged_in_scope) { PolicyFakeScope.new(false) }
  let(:resolver) { instance_double(DiscourseGuestCommentDelay::EffectiveDelayResolver) }
  let(:policy) { described_class.new(resolver: resolver) }

  it "keeps the first post visible before checking delay restrictions" do
    post = PolicyFakePost.new(1, Time.now, topic)

    expect(resolver).not_to receive(:visible_to_guest?)

    expect(policy.hidden?(post: post, scope: guest_scope)).to be(false)
    expect(policy.visible?(post: post, scope: guest_scope)).to be(true)
  end

  it "hides fresh replies from normal logged-in viewers by delegating to the resolver" do
    post = PolicyFakePost.new(2, Time.now, topic)

    expect(resolver)
      .to receive(:visible_to_guest?)
      .with(post: post, category: category)
      .and_return(false)

    expect(policy.hidden?(post: post, scope: logged_in_scope)).to be(true)
  end

  it "delegates anonymous reply age visibility to the effective delay resolver" do
    post = PolicyFakePost.new(2, Time.now, topic)

    expect(resolver)
      .to receive(:visible_to_guest?)
      .with(post: post, category: category)
      .and_return(false)

    expect(policy.hidden?(post: post, scope: guest_scope)).to be(true)
  end

  it "allows configured staff bypass when logged-in delay restrictions are enabled later" do
    post = PolicyFakePost.new(2, Time.now, topic)
    staff_viewer = PolicyFakeViewer.new(true, [])
    settings = PolicyFakeSettings.new(true, "")
    restricted_policy = described_class.new(
      resolver: resolver,
      site_settings: settings,
      logged_in_users_visible: false
    )

    expect(resolver).not_to receive(:visible_to_guest?)

    expect(restricted_policy.visible?(post: post, viewer: staff_viewer)).to be(true)
  end

  it "allows configured group bypass when logged-in delay restrictions are enabled later" do
    post = PolicyFakePost.new(2, Time.now, topic)
    group_viewer = PolicyFakeViewer.new(false, [PolicyFakeGroup.new("trusted_readers")])
    settings = PolicyFakeSettings.new(false, "trusted_readers, moderators")
    restricted_policy = described_class.new(
      resolver: resolver,
      site_settings: settings,
      logged_in_users_visible: false
    )

    expect(resolver).not_to receive(:visible_to_guest?)

    expect(restricted_policy.visible?(post: post, viewer: group_viewer)).to be(true)
  end

  it "allows group bypass when group list uses a native pipe-separated setting form" do
    post = PolicyFakePost.new(2, Time.now, topic)
    group_viewer = PolicyFakeViewer.new(false, [PolicyFakeGroup.new("trusted_readers")])
    settings = PolicyFakeSettings.new(false, "trusted_readers|moderators")
    restricted_policy = described_class.new(
      resolver: resolver,
      site_settings: settings,
      logged_in_users_visible: false
    )

    expect(resolver).not_to receive(:visible_to_guest?)

    expect(restricted_policy.visible?(post: post, viewer: group_viewer)).to be(true)
  end

  it "allows bypass when serializer scope wraps the current user" do
    post = PolicyFakePost.new(2, Time.now, topic)
    staff_viewer = PolicyFakeViewer.new(true, [])
    wrapped_viewer = PolicyFakeWrappedViewer.new(staff_viewer)
    settings = PolicyFakeSettings.new(true, "")
    restricted_policy = described_class.new(
      resolver: resolver,
      site_settings: settings,
      logged_in_users_visible: false
    )

    expect(resolver).not_to receive(:visible_to_guest?)

    expect(restricted_policy.visible?(post: post, scope: wrapped_viewer)).to be(true)
  end

  it "keeps malformed bypass group settings from granting access" do
    post = PolicyFakePost.new(2, Time.now, topic)
    group_viewer = PolicyFakeViewer.new(false, [PolicyFakeGroup.new("trusted_readers")])
    settings = PolicyFakeSettings.new(false, nil)
    restricted_policy = described_class.new(
      resolver: resolver,
      site_settings: settings,
      logged_in_users_visible: false
    )

    expect(resolver)
      .to receive(:visible_to_guest?)
      .with(post: post, category: category)
      .and_return(false)

    expect(restricted_policy.hidden?(post: post, viewer: group_viewer)).to be(true)
  end
end

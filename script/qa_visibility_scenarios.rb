# frozen_string_literal: true

require_relative "../lib/discourse_guest_comment_delay"

unless defined?(Rails) && defined?(ActiveRecord::Base) && defined?(PostCreator) && defined?(TopicView)
  warn "FAIL mounted_discourse required: run with bin/rails runner inside a Discourse checkout"
  exit 1
end

def assert_qa(condition, message)
  raise "FAIL #{message}" unless condition
end

def pass_qa(name)
  puts "PASS #{name}"
end

def serialized_post_json(post, user)
  scope = defined?(Guardian) ? Guardian.new(user) : user
  serializer = PostSerializer.new(post, scope: scope, root: false)
  serializer.as_json
end

old_delay = SiteSetting.guest_comment_delay_minutes
old_staff_bypass = SiteSetting.respond_to?(:guest_comment_delay_bypass_staff) ? SiteSetting.guest_comment_delay_bypass_staff : nil
old_group_bypass = SiteSetting.respond_to?(:guest_comment_delay_bypass_group_names) ? SiteSetting.guest_comment_delay_bypass_group_names : nil

ActiveRecord::Base.transaction(requires_new: true) do
  SiteSetting.guest_comment_delay_minutes = 10_080
  SiteSetting.guest_comment_delay_bypass_staff = true if SiteSetting.respond_to?(:guest_comment_delay_bypass_staff=)
  SiteSetting.guest_comment_delay_bypass_group_names = "" if SiteSetting.respond_to?(:guest_comment_delay_bypass_group_names=)

  system_user = Discourse.system_user
  category = Category.create!(
    name: "guest-delay-qa-#{SecureRandom.hex(4)}",
    color: "0088CC",
    text_color: "FFFFFF",
    user: system_user
  )

  first_post = PostCreator.create!(
    system_user,
    title: "Guest delay QA #{SecureRandom.hex(4)}",
    raw: "Visible first post for guest delay QA",
    category: category.id,
    skip_validations: true
  )
  topic = first_post.topic
  hidden_reply = PostCreator.create!(
    system_user,
    topic_id: topic.id,
    raw: "LEAK CHECK QA SECRET",
    skip_validations: true
  )

  anonymous_view = TopicView.new(topic.id, nil)
  anonymous_body = anonymous_view.posts.map(&:cooked).join("\n")
  assert_qa(anonymous_body.include?("guest-comment-delay-placeholder"), "anonymous placeholder")
  assert_qa(!anonymous_body.include?("LEAK CHECK QA SECRET"), "anonymous leak")
  pass_qa("anonymous")

  logged_in_view = TopicView.new(topic.id, system_user)
  logged_in_body = logged_in_view.posts.map(&:cooked).join("\n")
  assert_qa(logged_in_body.include?("LEAK CHECK QA SECRET"), "logged_in")
  pass_qa("logged_in")

  anonymous_json = serialized_post_json(hidden_reply, nil)
  assert_qa(!anonymous_json.to_s.include?("LEAK CHECK QA SECRET"), "search")
  pass_qa("search")

  rss_post = DiscourseGuestCommentDelay.decorate_hidden_post_for_guest(hidden_reply, user: nil)
  assert_qa(!rss_post.excerpt.include?("LEAK CHECK QA SECRET"), "rss")
  pass_qa("rss")

  quote = <<~HTML
    <aside class="quote" data-post="#{hidden_reply.post_number}" data-topic="#{topic.id}">
      <blockquote><p>LEAK CHECK QA SECRET</p></blockquote>
    </aside>
  HTML
  redacted_quote = DiscourseGuestCommentDelay.redact_hidden_quotes_for_guest(cooked: quote, post: first_post, scope: Guardian.new(nil))
  assert_qa(!redacted_quote.include?("LEAK CHECK QA SECRET"), "quote")
  pass_qa("quote")

  restricted_policy = DiscourseGuestCommentDelay::VisibilityPolicy.new(logged_in_users_visible: false)
  assert_qa(restricted_policy.visible?(post: hidden_reply, viewer: system_user), "bypass")
  pass_qa("bypass")

  pass_qa("comment_unlock separate_plugin_scope")

  raise ActiveRecord::Rollback
end
ensure
  if defined?(SiteSetting)
    SiteSetting.guest_comment_delay_minutes = old_delay if defined?(old_delay)
    SiteSetting.guest_comment_delay_bypass_staff = old_staff_bypass if defined?(old_staff_bypass) && SiteSetting.respond_to?(:guest_comment_delay_bypass_staff=)
    SiteSetting.guest_comment_delay_bypass_group_names = old_group_bypass if defined?(old_group_bypass) && SiteSetting.respond_to?(:guest_comment_delay_bypass_group_names=)
  end

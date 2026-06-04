# frozen_string_literal: true

require "yaml"

RSpec.describe "topic notice connector contract" do
  let(:connector_path) do
    File.expand_path(
      "../../assets/javascripts/discourse/connectors/topic-above-posts/guest-comment-delay-notice.gjs",
      __dir__
    )
  end
  let(:client_locale_path) { File.expand_path("../../config/locales/client.en.yml", __dir__) }

  it "defines a localized topic-above-posts connector for guest notice rendering" do
    source = File.read(connector_path)
    locale = YAML.safe_load_file(client_locale_path)
    topic_notice = locale.fetch("en").fetch("js").fetch("guest_comment_delay").fetch("topic_notice")

    expect(File.exist?(connector_path)).to be(true)
    expect(source).to include("@model.guest_comment_delay_notice")
    expect(source).to include('import { i18n } from "discourse-i18n"')
    expect(source).to include('resolveDelayMinutes')
    expect(source).to include('formatDelayDuration')
    expect(source).to include('i18n("guest_comment_delay.topic_notice"')
    expect(source).not_to include('buildGuestNoticeZh')
    expect(source).not_to include('登录后可立即查看')
    expect(topic_notice).to include("Some recent replies")
    expect(topic_notice).to include("%{delay_duration}")
    expect(source).to include('alert alert-info')
  end
end

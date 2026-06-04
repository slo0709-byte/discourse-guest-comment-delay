# frozen_string_literal: true

module DiscourseGuestCommentDelay
  module QuoteRedaction
    module_function

    def redact_hidden_quotes(cooked:, scope:, text: false)
      redacted = redact_quote_asides(cooked: cooked.to_s, scope: scope)

      text ? DiscourseGuestCommentDelay.text_from_html(redacted) : redacted
    end

    def redact_quote_asides(cooked:, scope:)
      redacted = +""
      cursor = 0

      while (match = cooked.match(%r{<aside\b[^>]*>}mi, cursor))
        opening_tag = match[0]
        quote_end = balanced_aside_end(cooked: cooked, opening_end: match.end(0))
        break unless quote_end

        redacted << cooked[cursor...match.begin(0)]
        quote_html = cooked[match.begin(0)...quote_end]
        quoted_post_number = html_attr(opening_tag, "data-post").to_i
        quoted_topic_id = html_attr(opening_tag, "data-topic").to_i
        quoted_post = DiscourseGuestCommentDelay.find_post_by_topic_and_number(topic_id: quoted_topic_id, post_number: quoted_post_number)

        redacted << if quote_aside_tag?(opening_tag) && quoted_post && DiscourseGuestCommentDelay.guest_hidden_post?(post: quoted_post, scope: scope)
          redact_quote_html(quote_html, delay_minutes: DiscourseGuestCommentDelay.delay_minutes_for_post(post: quoted_post))
        else
          quote_html
        end
        cursor = quote_end
      end

      redacted << cooked[cursor..].to_s
    end

    def quote_aside_tag?(opening_tag)
      html_attr(opening_tag, "class").to_s.split.include?("quote")
    end

    def html_attr(opening_tag, name)
      opening_tag.match(/\b#{Regexp.escape(name)}=["']([^"']*)["']/)&.[](1)
    end

    def balanced_aside_end(cooked:, opening_end:)
      depth = 1
      cursor = opening_end

      while (match = cooked.match(%r{</?aside\b[^>]*>}mi, cursor))
        depth += match[0].start_with?("<aside") ? 1 : -1
        return match.end(0) if depth.zero?

        cursor = match.end(0)
      end

      nil
    end

    def redact_quote_html(quote_html, delay_minutes:)
      quote_html.sub(
        %r{<blockquote\b[^>]*>.*?</blockquote>}mi,
        "<blockquote><p>#{ERB::Util.html_escape(DiscourseGuestCommentDelay.placeholder_text(delay_minutes: delay_minutes))}</p></blockquote>"
      )
    end
  end
end

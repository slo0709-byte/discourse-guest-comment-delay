# frozen_string_literal: true

module DiscourseGuestCommentDelay
  module RequestScopeExtension
    def process_action(*args, **kwargs, &block)
      DiscourseGuestCommentDelay.with_request_scope(current_user) { super(*args, **kwargs, &block) }
    end
  end
end

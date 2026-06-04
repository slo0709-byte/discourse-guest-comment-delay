# frozen_string_literal: true

module DiscourseGuestCommentDelay
  class VisibilityPolicy
    def initialize(resolver: EffectiveDelayResolver.new, site_settings: nil, logged_in_users_visible: false)
      @resolver = resolver
      @site_settings = site_settings
      @logged_in_users_visible = logged_in_users_visible
    end

    def hidden?(post:, viewer: nil, scope: nil)
      !visible?(post: post, viewer: viewer, scope: scope)
    end

    def visible?(post:, viewer: nil, scope: nil)
      resolved_scope = scope || viewer
      return true unless reply_post?(post)
      return true if bypass_viewer?(resolved_scope)
      return true if logged_in_viewer?(resolved_scope) && @logged_in_users_visible

      @resolver.visible_to_guest?(
        post: post,
        category: DiscourseGuestCommentDelay.category_for_post(post: post)
      )
    end

    private

    def logged_in_viewer?(viewer)
      !DiscourseGuestCommentDelay.guest_scope?(viewer)
    end

    def bypass_viewer?(viewer)
      viewer_candidates(viewer).any? { |candidate| staff_bypass?(candidate) || group_bypass?(candidate) }
    end

    def staff_bypass?(viewer)
      return false unless truthy_setting(:guest_comment_delay_bypass_staff)
      return false unless viewer.respond_to?(:staff?)

      viewer.staff?
    end

    def group_bypass?(viewer)
      allowed_group_names = bypass_group_names
      return false if allowed_group_names.empty?
      return false unless viewer.respond_to?(:groups)

      viewer.groups.any? do |group|
        group_name = group.respond_to?(:name) ? group.name.to_s : nil
        group_id = group.respond_to?(:id) ? group.id.to_s : nil

        allowed_group_names.include?(group_name) ||
          (!group_id.nil? && !group_id.empty? && allowed_group_names.include?(group_id))
      end
    end

    def viewer_candidates(viewer)
      candidates = [viewer]
      candidates << viewer.user if viewer.respond_to?(:user)
      candidates << viewer.current_user if viewer.respond_to?(:current_user)

      candidates.compact.uniq
    end

    def bypass_group_names
      group_list = setting_value(:guest_comment_delay_bypass_group_names)
      return [] if group_list.nil?

      groups = if group_list.is_a?(Array)
        group_list
      else
        group_list.to_s.split(/[|,]/)
      end

      groups.map(&:to_s).map(&:strip).reject(&:empty?)
    end

    def truthy_setting(name)
      value = setting_value(name)
      value == true || value.to_s == "true"
    end

    def setting_value(name)
      return @site_settings.public_send(name) if @site_settings&.respond_to?(name)
      return SiteSetting.public_send(name) if defined?(SiteSetting) && SiteSetting.respond_to?(name)

      nil
    end

    def reply_post?(post)
      post.respond_to?(:post_number) && post.post_number.to_i > 1
    end
  end
end

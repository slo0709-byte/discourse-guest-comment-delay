import { i18n } from "discourse-i18n";

const MINUTES_PER_HOUR = 60;

function resolveDelayMinutes(model) {
  const noticeDelayMinutes = Number(model?.guest_comment_delay_notice?.delay_minutes);

  if (Number.isFinite(noticeDelayMinutes) && noticeDelayMinutes > 0) {
    return noticeDelayMinutes;
  }

  const stateDelayMinutes = Number(model?.guest_comment_delay_state?.delay_minutes);

  if (Number.isFinite(stateDelayMinutes) && stateDelayMinutes > 0) {
    return stateDelayMinutes;
  }

  return null;
}

function formatDelayDuration(minutes) {
  if (!Number.isFinite(minutes) || minutes <= 0) {
    return i18n("guest_comment_delay.duration_unknown");
  }

  if (minutes % MINUTES_PER_HOUR === 0) {
    return i18n("guest_comment_delay.duration_hours", {
      count: minutes / MINUTES_PER_HOUR,
    });
  }

  return i18n("guest_comment_delay.duration_minutes", { count: minutes });
}

function buildGuestNotice(model) {
  const delayDuration = formatDelayDuration(resolveDelayMinutes(model));

  return i18n("guest_comment_delay.topic_notice", {
    delay_duration: delayDuration,
  });
}

<template>
  {{#if @model.guest_comment_delay_notice}}
    <div class="guest-comment-delay-notice alert alert-info">
      {{buildGuestNotice @model}}
    </div>
  {{/if}}
</template>

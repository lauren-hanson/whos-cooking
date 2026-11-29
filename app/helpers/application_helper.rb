module ApplicationHelper
  DEFAULT_DESCRIPTION = "Plan the meals for a group trip. Everyone picks a meal, says what they're making, and the shopping list builds itself."

  # Link-preview tags (iMessage, WhatsApp, Slack and friends read Open Graph).
  def link_preview_tags(title: "Who's Cooking", description: DEFAULT_DESCRIPTION)
    safe_join([
      tag.meta(property: "og:site_name", content: "Who's Cooking"),
      tag.meta(property: "og:type", content: "website"),
      tag.meta(property: "og:title", content: title),
      tag.meta(property: "og:description", content: description),
      tag.meta(property: "og:url", content: request.base_url + request.path),
      tag.meta(property: "og:image", content: "#{request.base_url}/og-image.png"),
      tag.meta(property: "og:image:width", content: "1200"),
      tag.meta(property: "og:image:height", content: "630"),
      tag.meta(property: "og:image:alt", content: "Who's Cooking: pick a meal for the trip"),
      tag.meta(name: "twitter:card", content: "summary_large_image"),
      tag.meta(name: "description", content: description)
    ], "\n    ")
  end
end

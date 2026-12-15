module RailsOnboarding
  # The words on the pages a member sees, in the language of the request.
  #
  # The engine's own words are in config/locales/*.yml. A locale it does not ship reads them in
  # English, as every locale did before they were translatable, rather than as "translation missing".
  #
  # What the host configures - a step's title, a milestone's description - stays in English in its
  # initializer, and is translated by adding a key that names it:
  #
  #   rails_onboarding.steps.<name>.title            (and .hint, .description)
  #   rails_onboarding.milestones.<key>.title        (and .description)
  #   rails_onboarding.welcome.features.<key>        for a welcome feature configured with a :key
  #   rails_onboarding.welcome.heading_text          for welcome_heading
  #   rails_onboarding.welcome.subheading_text       for welcome_subheading
  #
  # A step or milestone may name a key of its own instead, with :title_key, :hint_key or
  # :description_key. With neither, the configured words are shown.
  module Localization
    ENGLISH = YAML.load_file(File.expand_path("../../config/locales/en.yml", __dir__))
                  .dig("en", "rails_onboarding").deep_symbolize_keys.freeze

    module_function

    # One of the engine's own sentences. A key ending in _html escapes what it is given, and answers
    # markup.
    def text(key, **options)
      ActiveSupport::HtmlSafeTranslation.translate(
        "rails_onboarding.#{key}", default: ENGLISH.dig(*key.to_s.split(".").map(&:to_sym)), **options
      )
    end

    # What the host configured under +field+, translated where there is a translation.
    def configured(scope, config, field, id:)
      words = config[field]
      key = config[:"#{field}_key"] || ("rails_onboarding.#{scope}.#{id}.#{field}" if id)
      translation(key) || words
    end

    def step(step, field)
      configured("steps", step, field, id: step[:name])
    end

    def milestone(milestone, field)
      configured("milestones", milestone, field, id: milestone[:key])
    end

    def welcome_feature(feature)
      translation(feature[:text_key] || ("rails_onboarding.welcome.features.#{feature[:key]}" if feature[:key])) ||
        feature[:text]
    end

    # :heading or :subheading. The engine's own default is translated like the rest of its words; a
    # host's is shown as written unless it has a translation.
    def welcome(part)
      configured = RailsOnboarding.configuration.public_send(:"welcome_#{part}")
      translation("rails_onboarding.welcome.#{part}_text") ||
        (configured == ENGLISH.dig(:welcome, part) ? text("welcome.#{part}") : configured)
    end

    # nil, rather than "translation missing", when nobody has translated it.
    def translation(key)
      I18n.t(key, default: nil) if key.present?
    end
  end
end

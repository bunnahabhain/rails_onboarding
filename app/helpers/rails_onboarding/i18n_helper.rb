module RailsOnboarding
  # I18n Helper Module
  # Provides convenient methods for internationalization
  module I18nHelper
    # Translate a key with the rails_onboarding scope
    #
    # @param key [String, Symbol] Translation key
    # @param options [Hash] Translation options
    # @return [String] Translated string
    def t_onboarding(key, **options)
      I18n.t("rails_onboarding.#{key}", **options)
    end

    # Translate navigation text
    def t_nav(key, **options)
      t_onboarding("navigation.#{key}", **options)
    end

    # Translate action text
    def t_action(key, **options)
      t_onboarding("actions.#{key}", **options)
    end

    # Translate message text
    def t_message(key, **options)
      t_onboarding("messages.#{key}", **options)
    end

    # Translate error text
    def t_error(key, **options)
      t_onboarding("errors.#{key}", **options)
    end

    # Translate common text
    def t_common(key, **options)
      t_onboarding("common.#{key}", **options)
    end

    # Translate progress text
    def t_progress(key, **options)
      t_onboarding("progress.#{key}", **options)
    end

    # Translate milestone text
    def t_milestone(key, **options)
      t_onboarding("milestones.#{key}", **options)
    end

    # One of the engine's own sentences, in English where the locale has none. See Localization.
    def onboarding_text(key, **options)
      Localization.text(key, **options)
    end

    # A step's configured title, hint or description, translated where there is a translation.
    #
    # @param step [Hash] Step configuration
    def localized_step_title(step) = Localization.step(step, :title)
    def localized_step_hint(step) = Localization.step(step, :hint)
    def localized_step_description(step) = Localization.step(step, :description)

    # @param milestone [Hash] Milestone configuration
    def localized_milestone_title(milestone) = Localization.milestone(milestone, :title)
    def localized_milestone_description(milestone) = Localization.milestone(milestone, :description)

    def localized_welcome_heading = Localization.welcome(:heading)
    def localized_welcome_subheading = Localization.welcome(:subheading)
    def localized_welcome_feature(feature) = Localization.welcome_feature(feature)

    # Get available locales for onboarding
    #
    # @return [Array<Symbol>] Available locale codes
    def onboarding_locales
      I18n.available_locales.select do |locale|
        I18n.exists?("rails_onboarding", locale: locale)
      end
    end

    # Check if a locale is available
    #
    # @param locale [Symbol, String] Locale code
    # @return [Boolean] True if locale is available
    def locale_available?(locale)
      I18n.available_locales.include?(locale.to_sym) &&
        I18n.exists?("rails_onboarding", locale: locale)
    end

    # Get user's preferred locale
    #
    # @param user [User] User object
    # @return [Symbol] Locale code
    def user_locale(user)
      return I18n.default_locale unless user

      # Try to get locale from user
      user_locale = if user.respond_to?(:locale)
                      user.locale
      elsif user.respond_to?(:language)
                      user.language
      elsif user.respond_to?(:preferred_language)
                      user.preferred_language
      end

      return I18n.default_locale unless user_locale

      locale_sym = user_locale.to_sym
      locale_available?(locale_sym) ? locale_sym : I18n.default_locale
    end

    # Execute block with user's locale
    #
    # @param user [User] User object
    # @yield Block to execute with user's locale
    def with_user_locale(user, &block)
      I18n.with_locale(user_locale(user), &block)
    end
  end
end

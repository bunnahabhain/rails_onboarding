require "test_helper"

# The pages a member sees, in the language of the request, and a host's own configuration translated
# beside them.
class LocalizationTest < ActionDispatch::IntegrationTest
  Words = RailsOnboarding::Localization

  def setup
    @original_configuration = RailsOnboarding.configuration
    RailsOnboarding.reset_configuration!
    RailsOnboarding.configure do |config|
      config.enable_milestones = true
      config.onboarding_required_for = :all_users
      config.steps = [ { name: :welcome, title: "Welcome", icon: "👋", skippable: true },
                       { name: :profile, title: "Setup Profile", icon: "👤", skippable: false, hint: "Add your name" } ]
    end
    @user = users(:one)
    @user.update!(onboarding_completed: false, onboarding_current_step: "welcome", onboarding_skipped: false)
    sign_in @user
  end

  def teardown
    RailsOnboarding.instance_variable_set(:@configuration, @original_configuration)
    I18n.backend.reload!
  end

  def translate(locale, **words) = I18n.backend.store_translations(locale, rails_onboarding: words)

  test "the welcome step is in the request's language, and says which" do
    translate(:fr, steps: { profile: { title: "Votre profil" } })
    I18n.with_locale(:fr) { get "/rails_onboarding" }

    assert_response :success
    assert_select "html[lang=fr]"
    assert_select "h1", text: "Nous sommes ravis de vous accueillir!"
    assert_select ".feature-text", text: "Configurer votre profil"
    assert_select ".current-progress", text: "Étape 1"
    assert_select ".step-label", text: "Votre profil"
    assert_select ".step-label", text: "Welcome", count: 1
    assert_select "input[type=submit][value=?]", "Passer cette étape"
  end

  test "milestones are translated, and the points beside them" do
    key = RailsOnboarding.configuration.milestones.first[:key]
    translate(:fr, milestones: { key => { title: "Bienvenue à bord", description: "Le premier pas." } })
    I18n.with_locale(:fr) { get "/rails_onboarding/milestones" }

    assert_select "h1", text: "🏆 Vos réussites"
    assert_select ".milestone-name", text: "Bienvenue à bord"
    assert_select ".milestone-description", text: "Le premier pas."
  end

  test "English reads as it always has" do
    get "/rails_onboarding"
    assert_select "html[lang=en]"
    assert_select "h1", text: "We're excited to have you here!"
    assert_select ".current-progress", text: "Step 1"
    assert_select ".total-steps", text: "of 2"
    assert_select ".estimate-text", text: "Estimated time: About 3-5 minutes"
  end

  # These pages were English everywhere until they were translatable; "translation missing" would be
  # a step back for a host in a language the engine does not ship.
  test "a language the engine does not have reads its words in English" do
    available = I18n.available_locales
    I18n.available_locales = available + [ :de ]
    I18n.with_locale(:de) do
      assert_equal "Skip this step", Words.text("navigation.skip_step")
      assert_equal "Step 1 of 2: <b>", Words.text("banner.step_html", current: 1, total: 2, step: "<b>".html_safe)
      assert_equal "Add your name", Words.step(RailsOnboarding.configuration.steps.last, :hint)
    end
  ensure
    I18n.available_locales = available
  end

  test "a host's own heading is kept unless it has translated it" do
    RailsOnboarding.configuration.welcome_heading = "Hello from the host"
    I18n.with_locale(:fr) do
      assert_equal "Hello from the host", Words.welcome(:heading)
      translate(:fr, welcome: { heading_text: "Bonjour" })
      assert_equal "Bonjour", Words.welcome(:heading)
    end
  end

  test "a step can name a key of its own" do
    I18n.backend.store_translations(:fr, host: { first: "Premier" })
    step = { name: :first, title: "First", title_key: "host.first" }
    I18n.with_locale(:fr) { assert_equal "Premier", Words.step(step, :title) }
    I18n.with_locale(:en) { assert_equal "First", Words.step(step, :title) }
  end

  test "markup given to a sentence is escaped unless it is already safe" do
    assert_equal "Complete the &lt;i&gt; step in onboarding.", Words.text("milestones.how_step_html", step: "<i>")
  end

  test "every language has every word, with the same places to fill in" do
    files = %w[en fr es].map do |locale|
      YAML.load_file(RailsOnboarding::Engine.root.join("config/locales/#{locale}.yml"))[locale]
    end
    english, *others = files.map { |words| flatten(words) }
    others.each do |words|
      assert_equal english.keys.sort, words.keys.sort
      english.each { |key, text| assert_equal text.scan(/%\{\w+\}/).sort, words[key].scan(/%\{\w+\}/).sort, key }
    end
  end

  # The controller writes over what the server rendered. With no values given it wrote "Step 1" and
  # 0% on every step, in English.
  test "the progress controller leaves the server's text alone unless told the step" do
    source = RailsOnboarding::Engine.root.join("app/assets/javascripts/rails_onboarding/progress_controller.js").read
    assert_includes source, "progressText && this.hasCurrentStepValue"
    assert_includes source, "progressFill && this.hasProgressValue"
  end

  test "the tour and tooltips take their own words from the page" do
    scripts = RailsOnboarding::Engine.root.join("app/assets/javascripts/rails_onboarding")
    assert_no_match(/`Step \$/, scripts.join("tour_controller.js").read)
    assert_no_match(/aria-label="Dismiss"/, scripts.join("tooltip_controller.js").read)
  end

  private

  def flatten(words, prefix = nil)
    words.each_with_object({}) do |(key, value), all|
      path = [ prefix, key ].compact.join(".")
      value.is_a?(Hash) ? all.merge!(flatten(value, path)) : all[path] = value
    end
  end
end

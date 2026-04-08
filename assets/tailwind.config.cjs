module.exports = {
  content: [
    "../deps/salad_ui/lib/**/*.ex",
    "./js/**/*.js",
    "./svelte/**/*.{js,ts,svelte}",
    "./vendor/live_svelte/**/*.{ex,heex}",
    "../lib/autopublish_ai_web/**/*.*ex",
  ],
  theme: {
    extend: {
      colors: require("./tailwind.colors.json"),
    },
  },
  plugins: [
    require("@tailwindcss/typography"),
    require("./vendor/tailwindcss-animate.cjs"),
  ],
};

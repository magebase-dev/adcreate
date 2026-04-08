import { defineI18n } from "fumadocs-core/i18n";
import { defineI18nUI } from "fumadocs-ui/i18n";

export const i18n = defineI18n({
  languages: ["en"],
  defaultLanguage: "en",
  hideLocale: "never",
});

export const i18nUI = defineI18nUI(i18n, {
  en: {
    displayName: "English",
  },
});

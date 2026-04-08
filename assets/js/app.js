import "../css/app.css";
import "./phoenix-css-modules.js";
import "phoenix_html";
import { Socket } from "phoenix";
import { LiveSocket } from "phoenix_live_view";
import { getHooks } from "live_svelte";
import CommandSearch from "../svelte/CommandSearch.svelte";
import ArticleEditor from "../svelte/ArticleEditor.svelte";
import AnalyticsAreaChart from "../svelte/AnalyticsAreaChart.svelte";
import { initThemeSearch } from "./theme-search";

const csrfToken = document
  .querySelector("meta[name='csrf-token']")
  ?.getAttribute("content");

if (import.meta.env.PROD && "serviceWorker" in navigator) {
  navigator.serviceWorker.getRegistrations().then((registrations) => {
    registrations.forEach((registration) => {
      registration.unregister();
    });
  });
}

const { SvelteHook } = getHooks({
  CommandSearch,
  ArticleEditor,
  AnalyticsAreaChart,
});

const applySidebarPopoverPosition = (element) => {
  element.style.setProperty("position", "fixed", "important");
  element.style.setProperty("inset", "auto auto 12px 232px", "important");
  element.style.setProperty("left", "228px", "important");
  element.style.setProperty("top", "auto", "important");
  element.style.setProperty("right", "auto", "important");
  element.style.setProperty("bottom", "12px", "important");
  element.style.setProperty("margin", "0", "important");
  element.style.setProperty("transform", "none", "important");
  element.style.setProperty("translate", "none", "important");
  element.style.setProperty(
    "width",
    "min(18rem, calc(100vw - 24px))",
    "important",
  );
  element.style.setProperty(
    "max-height",
    "min(24rem, calc(100vh - 24px))",
    "important",
  );
};

const Hooks = {
  SvelteHook,
  SidebarPopover: {
    mounted() {
      this.positionPopover = () => {
        if (this.el.matches(":popover-open")) {
          applySidebarPopoverPosition(this.el);
        }
      };

      this.el.addEventListener("toggle", this.positionPopover);
      this.positionPopover();
    },

    destroyed() {
      this.el.removeEventListener("toggle", this.positionPopover);
    },
  },
};

const scheduleFlashDismissal = (flash) => {
  if (flash.dataset.flashDismissScheduled === "true") return;

  const timeoutValue = Number.parseInt(
    flash.dataset.flashAutoDismiss || "5000",
    10,
  );
  if (!Number.isFinite(timeoutValue) || timeoutValue <= 0) return;

  flash.dataset.flashDismissScheduled = "true";

  window.setTimeout(() => {
    if (!document.contains(flash)) return;

    const closeButton = flash.querySelector(
      "button[aria-label='Dismiss notification']",
    );
    if (closeButton) closeButton.click();

    window.setTimeout(() => {
      flash.remove();
    }, 180);
  }, timeoutValue);
};

const initAutoDismissFlashes = () => {
  document.querySelectorAll(".salad-flash").forEach(scheduleFlashDismissal);

  const observer = new MutationObserver((mutations) => {
    mutations.forEach((mutation) => {
      mutation.addedNodes.forEach((node) => {
        if (!(node instanceof Element)) return;

        if (node.matches(".salad-flash")) scheduleFlashDismissal(node);
        node.querySelectorAll?.(".salad-flash").forEach(scheduleFlashDismissal);
      });
    });
  });

  observer.observe(document.body, { childList: true, subtree: true });
};

const liveSocket = new LiveSocket("/live", Socket, {
  params: { _csrf_token: csrfToken },
  timeout: 30000,
  hooks: Hooks,
});

liveSocket.connect();
window.liveSocket = liveSocket;

// Animate on scroll — native IntersectionObserver, no library.
const initAos = () => {
  const items = document.querySelectorAll("[data-aos]");
  if (!items.length) return;
  const io = new IntersectionObserver(
    (entries) => {
      entries.forEach((e) => {
        if (e.isIntersecting) {
          e.target.classList.add("aos-visible");
          io.unobserve(e.target);
        }
      });
    },
    { rootMargin: "0px 0px -60px 0px", threshold: 0.05 },
  );
  items.forEach((el) => io.observe(el));
};
initAos();
initAutoDismissFlashes();
initThemeSearch();

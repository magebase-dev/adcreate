// js/live_svelte/utils.js
function normalizeComponents(components) {
  if (
    !Array.isArray(components.default) ||
    !Array.isArray(components.filenames)
  )
    return components;
  const normalized = {};
  for (const [index, module] of components.default.entries()) {
    const Component = module.default;
    const name = components.filenames[index]
      .replace("../svelte/", "")
      .replace(".svelte", "");
    normalized[name] = Component;
  }
  return normalized;
}
function decodeB64ToUTF8(b64) {
  const chars = Uint8Array.from(atob(b64), (c) => c.charCodeAt(0));
  return new TextDecoder().decode(chars);
}

// js/live_svelte/render.js
import { render } from "svelte/server";
import { createRawSnippet } from "svelte";
function getRender(components) {
  components = normalizeComponents(components);
  return function r(name, props, slots) {
    const snippets = Object.fromEntries(
      Object.entries(slots).map(([slotName, v]) => {
        const snippet = createRawSnippet((name2) => {
          return {
            render: () => v,
          };
        });
        if (slotName === "default") return ["children", snippet];
        else return [slotName, snippet];
      }),
    );
    return render(components[name], { props: { ...props, ...snippets } });
  };
}

// js/live_svelte/hooks.svelte.js
import * as $ from "svelte/internal/client";
import {
  mount,
  hydrate,
  unmount,
  createRawSnippet as createRawSnippet2,
} from "svelte";
function getAttributeJson(ref, attributeName) {
  const data = ref.el.getAttribute(attributeName);
  return data ? JSON.parse(data) : {};
}
function getSlots(ref) {
  let snippets = {};
  for (const slotName in getAttributeJson(ref, "data-slots")) {
    const base64 = getAttributeJson(ref, "data-slots")[slotName];
    const element = document.createElement("div");
    element.innerHTML = decodeB64ToUTF8(base64).trim();
    const snippet = createRawSnippet2((name) => {
      return { render: () => element.outerHTML };
    });
    if (slotName === "default") snippets["children"] = snippet;
    else snippets[slotName] = snippet;
  }
  return snippets;
}
function getLiveJsonProps(ref) {
  const json = getAttributeJson(ref, "data-live-json");
  if (!Array.isArray(json)) return json;
  const liveJsonData = {};
  for (const liveJsonVariable of json) {
    const data = window[liveJsonVariable];
    if (data) liveJsonData[liveJsonVariable] = data;
  }
  return liveJsonData;
}
function getProps(ref) {
  return {
    ...getAttributeJson(ref, "data-props"),
    ...getLiveJsonProps(ref),
    ...getSlots(ref),
    live: ref,
  };
}
function update_state(ref) {
  const newProps = getProps(ref);
  for (const key in newProps) {
    ref._instance.state[key] = newProps[key];
  }
}
function getHooks(components) {
  components = normalizeComponents(components);
  const SvelteHook = {
    mounted() {
      let state = $.proxy(getProps(this));
      const componentName = this.el.getAttribute("data-name");
      if (!componentName) throw new Error("Component name must be provided");
      const Component = components[componentName];
      if (!Component)
        throw new Error(`Unable to find ${componentName} component.`);
      for (const liveJsonElement of Object.keys(
        getAttributeJson(this, "data-live-json"),
      )) {
        window.addEventListener(
          `${liveJsonElement}_initialized`,
          (_event) => update_state(this),
          false,
        );
        window.addEventListener(
          `${liveJsonElement}_patched`,
          (_event) => update_state(this),
          false,
        );
      }
      const target = this.el.querySelector("[data-svelte-target]");
      if (!this.el.hasAttribute("data-ssr")) {
        target.innerHTML = "";
      }
      const hydrateOrMount = this.el.hasAttribute("data-ssr") ? hydrate : mount;
      this._instance = hydrateOrMount(Component, { target, props: state });
      this._instance.state = state;
    },
    updated() {
      update_state(this);
    },
    destroyed() {
      if (this._instance)
        window.addEventListener(
          "phx:page-loading-stop",
          () => unmount(this._instance),
          { once: true },
        );
    },
  };
  return { SvelteHook };
}
export { getHooks, getRender };
//# sourceMappingURL=live_svelte.esm.js.map

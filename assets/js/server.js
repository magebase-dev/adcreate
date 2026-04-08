import { getRender } from "live_svelte";
import CommandSearch from "../svelte/CommandSearch.svelte";
import ArticleEditor from "../svelte/ArticleEditor.svelte";
import AnalyticsAreaChart from "../svelte/AnalyticsAreaChart.svelte";
import LandingRouteGrid from "../svelte/LandingRouteGrid.svelte";

export const render = getRender({
  CommandSearch,
  ArticleEditor,
  AnalyticsAreaChart,
  LandingRouteGrid,
});

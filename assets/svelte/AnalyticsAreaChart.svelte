<script>
  import styles from "../css/AnalyticsAreaChart.module.css";
  import { createClassName } from "./css-modules.js";

  const chartWidth = 720;
  const chartHeight = 280;
  const chartPadding = { top: 24, right: 24, bottom: 42, left: 88 };
  const chartGridLines = [50, 110, 170, 230, chartHeight - chartPadding.bottom];

  let {
    title = "Total visitors",
    subtitle = "Showing total visitors for the last 3 months",
    source_label = "Google Search Console clicks",
    metric_label = "visitors",
    series = [],
  } = $props();

  let hoveredIndex = $state(null);
  const cx = createClassName(styles);

  const chartData = $derived(
    series
      .map((point) => {
        const date = point?.date ? new Date(point.date) : null;
        const visitors = Number(point?.visitors ?? point?.clicks ?? 0);

        if (
          !date ||
          Number.isNaN(date.getTime()) ||
          !Number.isFinite(visitors)
        ) {
          return null;
        }

        return {
          date,
          visitors,
          dateLabel: formatDate(date),
        };
      })
      .filter(Boolean),
  );

  $effect(() => {
    if (chartData.length === 0) {
      hoveredIndex = null;
      return;
    }

    if (hoveredIndex === null || hoveredIndex >= chartData.length) {
      hoveredIndex = chartData.length - 1;
    }
  });

  const chartMax = $derived(
    chartData.length === 0
      ? 1
      : Math.max(...chartData.map((point) => point.visitors), 1) * 1.18,
  );

  const chartYAxisTicks = $derived.by(() => {
    const maxValue = Math.max(Math.ceil(chartMax), 1);
    const tickValues = [
      maxValue,
      Math.round(maxValue * 0.75),
      Math.round(maxValue * 0.5),
      Math.round(maxValue * 0.25),
      0,
    ];

    return chartGridLines.map((y, index) => ({
      y,
      value: tickValues[index],
    }));
  });

  const chartPoints = $derived(
    chartData.map((point, index) => ({
      ...point,
      x:
        chartData.length === 1
          ? chartWidth / 2
          : chartPadding.left +
            (index / (chartData.length - 1)) *
              (chartWidth - chartPadding.left - chartPadding.right),
      y:
        chartHeight -
        chartPadding.bottom -
        (point.visitors / chartMax) *
          (chartHeight - chartPadding.top - chartPadding.bottom),
    })),
  );

  const selectedPoint = $derived(
    chartPoints[hoveredIndex] ?? chartPoints[chartPoints.length - 1] ?? null,
  );
  const firstPoint = $derived(chartPoints[0] ?? null);
  const lastPoint = $derived(chartPoints[chartPoints.length - 1] ?? null);

  const trendLabel = $derived.by(() => {
    if (!firstPoint || !lastPoint || firstPoint.visitors === 0) {
      return "No change yet";
    }

    const percent =
      ((lastPoint.visitors - firstPoint.visitors) / firstPoint.visitors) * 100;
    const prefix = percent >= 0 ? "+" : "";

    return `${prefix}${Math.round(percent * 10) / 10}% vs start`;
  });

  const trendState = $derived.by(() => {
    if (!firstPoint || !lastPoint) return "neutral";

    return lastPoint.visitors >= firstPoint.visitors ? "up" : "down";
  });

  const rangeLabel = $derived.by(() => {
    if (!firstPoint || !lastPoint) return "";

    return `${firstPoint.dateLabel} - ${lastPoint.dateLabel}`;
  });

  function formatDate(date) {
    return new Intl.DateTimeFormat("en", {
      month: "short",
      day: "numeric",
    }).format(date);
  }

  function buildPath(points, closeY = null) {
    if (points.length === 0) return "";

    const line = points
      .map((point, index) => `${index === 0 ? "M" : "L"} ${point.x} ${point.y}`)
      .join(" ");

    if (closeY === null) {
      return line;
    }

    return `${line} L ${points[points.length - 1].x} ${closeY} L ${points[0].x} ${closeY} Z`;
  }

  function handlePointerMove(event) {
    if (chartPoints.length === 0) return;

    const bounds = event.currentTarget.getBoundingClientRect();
    const ratio = (event.clientX - bounds.left) / bounds.width;
    const clamped = Math.min(Math.max(ratio, 0), 1);

    hoveredIndex = Math.round(clamped * (chartPoints.length - 1));
  }

  function handlePointerLeave() {
    hoveredIndex = chartPoints.length > 0 ? chartPoints.length - 1 : null;
  }

  function formatTrendValue(value) {
    return new Intl.NumberFormat("en").format(value);
  }
</script>

<div class={cx("analytics-area-chart")}>
  <div class={cx("analytics-area-chart__head")}>
    <div class={cx("analytics-area-chart__copy")}>
      <p class={cx("analytics-area-chart__eyebrow type-mono")}>Growth proof</p>
      <h3 class={cx("analytics-area-chart__title type-display")}>{title}</h3>
      <p class={cx("analytics-area-chart__subtitle")}>{subtitle}</p>
    </div>

    <div
      class={cx(
        `analytics-area-chart__trend analytics-area-chart__trend--${trendState}`,
      )}
    >
      <strong
        >{selectedPoint
          ? `${formatTrendValue(selectedPoint.visitors)} ${metric_label}`
          : "0"}</strong
      >
      <span>{trendLabel}</span>
      <small>{source_label}</small>
    </div>
  </div>

  {#if chartPoints.length > 0}
    <div class={cx("analytics-area-chart__plot")}>
      <svg
        class={cx("analytics-area-chart__svg")}
        viewBox={`0 0 ${chartWidth} ${chartHeight}`}
        role="img"
        aria-label={`${title}. ${subtitle}. ${rangeLabel}.`}
        onpointermove={handlePointerMove}
        onpointerleave={handlePointerLeave}
      >
        {#if metric_label}
          <text
            class={cx("analytics-area-chart__axis-title")}
            x={chartPadding.left - 20}
            y={chartPadding.top - 6}
            text-anchor="end"
          >
            {metric_label}
          </text>
        {/if}

        {#each chartYAxisTicks as tick}
          <text
            class={cx("analytics-area-chart__axis-value")}
            x={chartPadding.left - 12}
            y={tick.y}
            dominant-baseline="middle"
            text-anchor="end"
          >
            {formatTrendValue(tick.value)}
          </text>
        {/each}

        <defs>
          <linearGradient
            id="analytics-area-chart-fill"
            x1="0"
            x2="0"
            y1="0"
            y2="1"
          >
            <stop offset="0%" stop-color="#3b82f6" stop-opacity="0.34" />
            <stop offset="100%" stop-color="#c4f82a" stop-opacity="0.03" />
          </linearGradient>
          <linearGradient
            id="analytics-area-chart-stroke"
            x1="0"
            x2="1"
            y1="0"
            y2="0"
          >
            <stop offset="0%" stop-color="#c4f82a" />
            <stop offset="100%" stop-color="#3b82f6" />
          </linearGradient>
        </defs>

        <g class={cx("analytics-area-chart__grid")}>
          {#each chartGridLines as y}
            <line
              x1={chartPadding.left}
              x2={chartWidth - chartPadding.right}
              y1={y}
              y2={y}
            />
          {/each}
        </g>

        <path
          class={cx("analytics-area-chart__area")}
          d={buildPath(chartPoints, chartHeight - chartPadding.bottom)}
          fill="url(#analytics-area-chart-fill)"
        />
        <path
          class={cx("analytics-area-chart__line")}
          d={buildPath(chartPoints)}
          fill="none"
          stroke="url(#analytics-area-chart-stroke)"
        />

        {#if selectedPoint}
          <line
            class={cx("analytics-area-chart__hover-line")}
            x1={selectedPoint.x}
            x2={selectedPoint.x}
            y1={chartPadding.top}
            y2={chartHeight - chartPadding.bottom}
          />
        {/if}

        {#each chartPoints as point, index}
          <circle
            class={cx(
              `analytics-area-chart__dot${hoveredIndex === index ? " selected" : ""}`,
            )}
            cx={point.x}
            cy={point.y}
            r={hoveredIndex === index ? 4.8 : 3.2}
          />
        {/each}
      </svg>

      {#if selectedPoint}
        <div class={cx("analytics-area-chart__tooltip")}>
          <span>{selectedPoint.dateLabel}</span>
          <strong
            >{formatTrendValue(selectedPoint.visitors)} {metric_label}</strong
          >
        </div>
      {/if}
    </div>

    <div class={cx("analytics-area-chart__footer")}>
      <span>{firstPoint?.dateLabel}</span>
      <span>{rangeLabel}</span>
      <span>{chartPoints.length} daily points</span>
    </div>
  {:else}
    <div class={cx("analytics-area-chart__empty")}>
      <div class={cx("analytics-area-chart__empty-visual")} aria-hidden="true">
        <div class={cx("analytics-area-chart__empty-pill")}>0</div>
        <div class={cx("analytics-area-chart__empty-bars")}>
          <span></span>
          <span></span>
          <span></span>
          <span></span>
        </div>
      </div>

      <div class={cx("analytics-area-chart__empty-copy")}>
        <strong>No verified analytics yet.</strong>
        <p>
          Search Console has not returned a trusted 90-day snapshot for this
          site, so the chart stays at zero until real data arrives.
        </p>
      </div>

      <div class={cx("analytics-area-chart__empty-stats")} aria-hidden="true">
        <span>
          <strong>0</strong>
          <small>clicks</small>
        </span>
        <span>
          <strong>0</strong>
          <small>impressions</small>
        </span>
        <span>
          <strong>0%</strong>
          <small>ctr</small>
        </span>
      </div>
    </div>
  {/if}
</div>

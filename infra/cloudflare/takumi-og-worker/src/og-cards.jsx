const palette = {
  bg: "#f9f9fb",
  surface: "#ffffff",
  surfaceSoft: "#ededef",
  border: "#e2e2e4",
  ink: "#111111",
  muted: "#60606b",
  lime: "#c4f82a",
  violet: "#6d28d9",
  orange: "#f97316",
  dark: "#0d0d18",
  darkSoft: "#13131f",
};

const fill = {
  width: "100%",
  height: "100%",
};

const cardFrame = {
  display: "flex",
  width: "100%",
  height: "100%",
  position: "relative",
  overflow: "hidden",
};

const titleStyle = {
  fontFamily: "Space Grotesk",
  fontSize: 78,
  fontWeight: 700,
  lineHeight: 1.02,
  letterSpacing: "-0.05em",
  color: "#ffffff",
  textWrap: "balance",
};

const bodyStyle = {
  fontFamily: "Manrope",
  fontSize: 30,
  fontWeight: 500,
  lineHeight: 1.35,
  color: "rgba(255,255,255,0.76)",
  maxWidth: "92%",
};

const monoPill = (content, colors = {}) => (
  <div
    style={{
      display: "inline-flex",
      alignItems: "center",
      justifyContent: "center",
      padding: "10px 16px",
      borderRadius: 999,
      backgroundColor: colors.backgroundColor || "rgba(255,255,255,0.08)",
      borderWidth: 1,
      borderStyle: "solid",
      borderColor: colors.borderColor || "rgba(255,255,255,0.14)",
      color: colors.color || "#ffffff",
      fontFamily: "Space Mono",
      fontSize: 18,
      fontWeight: 700,
      letterSpacing: "0.16em",
      textTransform: "uppercase",
    }}
  >
    {content}
  </div>
);

const StatChip = ({ label, value, dark = false }) => (
  <div
    style={{
      display: "flex",
      flexDirection: "column",
      gap: "8px",
      minWidth: 170,
      padding: "18px 20px",
      borderRadius: 22,
      backgroundColor: dark ? "rgba(255,255,255,0.06)" : palette.surface,
      borderWidth: 1,
      borderStyle: "solid",
      borderColor: dark ? "rgba(255,255,255,0.1)" : palette.border,
      boxShadow: dark
        ? "0 12px 36px rgba(0,0,0,0.18)"
        : "0 24px 64px rgba(17,17,17,0.08)",
    }}
  >
    <span
      style={{
        fontFamily: "Space Mono",
        fontSize: 15,
        fontWeight: 700,
        letterSpacing: "0.16em",
        textTransform: "uppercase",
        color: dark ? "rgba(255,255,255,0.55)" : palette.muted,
      }}
    >
      {label}
    </span>
    <span
      style={{
        fontFamily: dark ? "Space Grotesk" : "Manrope",
        fontSize: 34,
        fontWeight: 700,
        color: dark ? "#ffffff" : palette.ink,
      }}
    >
      {value}
    </span>
  </div>
);

const Glow = ({ top, left, right, bottom, color, opacity = 1, size }) => (
  <div
    style={{
      position: "absolute",
      top,
      left,
      right,
      bottom,
      width: size,
      height: size,
      borderRadius: "999px",
      backgroundColor: color,
      opacity,
      filter: "blur(80px)",
    }}
  />
);

const GridOverlay = ({ color = "rgba(255,255,255,0.08)", opacity = 1 }) => (
  <div
    style={{
      position: "absolute",
      inset: 0,
      opacity,
      backgroundImage: `linear-gradient(${color} 1px, transparent 1px), linear-gradient(90deg, ${color} 1px, transparent 1px)`,
      backgroundSize: "72px 72px",
    }}
  />
);

function LandingCard({ payload }) {
  return (
    <div
      style={{
        ...cardFrame,
        backgroundImage: `linear-gradient(135deg, ${palette.dark} 0%, ${palette.darkSoft} 56%, #0f0f1a 100%)`,
        padding: "52px",
      }}
    >
      <Glow top={-120} left={-40} size={360} color="rgba(124,58,237,0.38)" />
      <Glow
        bottom={-140}
        right={-20}
        size={320}
        color="rgba(196,248,42,0.24)"
      />
      <GridOverlay />

      <div
        style={{
          ...fill,
          display: "flex",
          justifyContent: "space-between",
          gap: "32px",
          position: "relative",
        }}
      >
        <div
          style={{
            display: "flex",
            flexDirection: "column",
            justifyContent: "space-between",
            width: "64%",
          }}
        >
          <div
            style={{ display: "flex", flexDirection: "column", gap: "24px" }}
          >
            {monoPill(payload.eyebrow || "Autonomous publishing", {
              backgroundColor: "rgba(196,248,42,0.12)",
              borderColor: "rgba(196,248,42,0.24)",
              color: palette.lime,
            })}

            <div style={titleStyle}>{payload.title}</div>
            <div style={bodyStyle}>{payload.description}</div>
          </div>

          <div
            style={{ display: "flex", flexDirection: "column", gap: "22px" }}
          >
            <div style={{ display: "flex", gap: "16px" }}>
              <StatChip label="Workflow" value="Research → Publish" dark />
              <StatChip label="Cadence" value="Daily SEO Output" dark />
            </div>
            <div style={{ display: "flex", alignItems: "center", gap: "18px" }}>
              {monoPill(payload.cta || "Start Writing for Free", {
                backgroundColor: palette.lime,
                borderColor: palette.lime,
                color: palette.ink,
              })}
              <span
                style={{
                  fontFamily: "Manrope",
                  fontSize: 22,
                  fontWeight: 600,
                  color: "rgba(255,255,255,0.56)",
                }}
              >
                {payload.site}
              </span>
            </div>
          </div>
        </div>

        <div
          style={{
            width: "36%",
            display: "flex",
            flexDirection: "column",
            justifyContent: "center",
            gap: "18px",
          }}
        >
          <div
            style={{
              display: "flex",
              flexDirection: "column",
              gap: "16px",
              padding: "24px",
              borderRadius: 30,
              backgroundColor: "rgba(255,255,255,0.08)",
              borderWidth: 1,
              borderStyle: "solid",
              borderColor: "rgba(255,255,255,0.14)",
              boxShadow: "0 18px 52px rgba(0,0,0,0.22)",
              transform: "rotate(-4deg)",
            }}
          >
            <span
              style={{
                fontFamily: "Space Mono",
                fontSize: 16,
                fontWeight: 700,
                color: palette.lime,
                letterSpacing: "0.16em",
                textTransform: "uppercase",
              }}
            >
              AI Brief
            </span>
            <div
              style={{
                fontFamily: "Space Grotesk",
                fontSize: 30,
                fontWeight: 700,
                color: "#ffffff",
                lineHeight: 1.15,
              }}
            >
              Briefs that already know the angle, entity map, and publish slot.
            </div>
          </div>

          <div
            style={{
              display: "flex",
              flexDirection: "column",
              gap: "14px",
              padding: "20px 22px",
              borderRadius: 26,
              backgroundColor: palette.surface,
              borderWidth: 1,
              borderStyle: "solid",
              borderColor: "rgba(255,255,255,0.18)",
              boxShadow: "0 24px 64px rgba(0,0,0,0.2)",
              transform: "rotate(3deg)",
            }}
          >
            <span
              style={{
                fontFamily: "Space Mono",
                fontSize: 15,
                fontWeight: 700,
                color: palette.violet,
                letterSpacing: "0.14em",
                textTransform: "uppercase",
              }}
            >
              Publish queue
            </span>
            <div
              style={{
                fontFamily: "Manrope",
                fontSize: 24,
                fontWeight: 700,
                color: palette.ink,
                lineHeight: 1.25,
              }}
            >
              Brief approved. Draft ready. Scheduler locked.
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}

function DocsCard({ payload, tone = "dark" }) {
  const isPaper = tone === "paper";
  const isComparison = tone === "comparison";

  return (
    <div
      style={{
        ...cardFrame,
        backgroundColor: isPaper ? palette.surface : "#050505",
        color: isPaper ? palette.ink : "#ffffff",
        backgroundImage: isPaper
          ? "linear-gradient(145deg, #ffffff 0%, #f4f4f6 100%)"
          : `linear-gradient(to bottom right, ${palette.violet}, transparent 55%)`,
      }}
    >
      {!isPaper ? (
        <GridOverlay color="rgba(196,248,42,0.06)" opacity={0.55} />
      ) : null}

      <div
        style={{
          ...fill,
          display: "flex",
          justifyContent: "space-between",
          gap: "24px",
          padding: "58px 54px",
          position: "relative",
        }}
      >
        <div
          style={{
            width: isComparison ? "63%" : "70%",
            display: "flex",
            flexDirection: "column",
            justifyContent: "space-between",
          }}
        >
          <div
            style={{ display: "flex", flexDirection: "column", gap: "24px" }}
          >
            {monoPill(payload.eyebrow || payload.page.replaceAll("_", " "), {
              backgroundColor: isPaper
                ? palette.surfaceSoft
                : "rgba(255,255,255,0.08)",
              borderColor: isPaper ? palette.border : "rgba(255,255,255,0.12)",
              color: isPaper ? palette.ink : "#ffffff",
            })}
            <div
              style={{
                ...titleStyle,
                color: isPaper ? palette.ink : "#ffffff",
                fontSize: isComparison ? 72 : 78,
              }}
            >
              {payload.title}
            </div>
            <div
              style={{
                ...bodyStyle,
                color: isPaper ? palette.muted : "rgba(255,255,255,0.72)",
              }}
            >
              {payload.description}
            </div>
          </div>

          <div style={{ display: "flex", alignItems: "center", gap: "20px" }}>
            <div
              style={{
                display: "flex",
                width: 68,
                height: 68,
                borderRadius: 22,
                backgroundColor: isPaper
                  ? palette.lime
                  : "rgba(196,248,42,0.16)",
                alignItems: "center",
                justifyContent: "center",
                color: isPaper ? palette.ink : palette.lime,
                fontFamily: "Space Grotesk",
                fontSize: 28,
                fontWeight: 700,
              }}
            >
              AI
            </div>
            <div
              style={{ display: "flex", flexDirection: "column", gap: "8px" }}
            >
              <span
                style={{
                  fontFamily: isPaper ? "Manrope" : "Space Grotesk",
                  fontSize: 30,
                  fontWeight: 700,
                  color: isPaper ? palette.ink : "#ffffff",
                }}
              >
                {payload.site}
              </span>
              <span
                style={{
                  fontFamily: "Space Mono",
                  fontSize: 18,
                  fontWeight: 700,
                  letterSpacing: "0.16em",
                  textTransform: "uppercase",
                  color: isPaper ? palette.violet : "rgba(255,255,255,0.62)",
                }}
              >
                {payload.meta || "Marketing page"}
              </span>
            </div>
          </div>
        </div>

        <div
          style={{
            width: isComparison ? "37%" : "30%",
            display: "flex",
            flexDirection: "column",
            justifyContent: "flex-end",
            gap: "14px",
          }}
        >
          {isComparison ? (
            <div
              style={{
                display: "flex",
                flexDirection: "column",
                gap: "12px",
                padding: "24px",
                borderRadius: 28,
                backgroundColor: isPaper
                  ? palette.surface
                  : "rgba(255,255,255,0.07)",
                borderWidth: 1,
                borderStyle: "solid",
                borderColor: isPaper
                  ? palette.border
                  : "rgba(255,255,255,0.12)",
              }}
            >
              <div
                style={{
                  display: "flex",
                  justifyContent: "space-between",
                  fontFamily: "Space Mono",
                  fontSize: 16,
                  fontWeight: 700,
                  letterSpacing: "0.14em",
                  textTransform: "uppercase",
                  color: isPaper ? palette.muted : "rgba(255,255,255,0.6)",
                }}
              >
                <span>Draft</span>
                <span>System</span>
              </div>
              <StatChip label="Prompting" value="Manual" dark={!isPaper} />
              <StatChip label="Publish" value="Automated" dark={!isPaper} />
            </div>
          ) : (
            <>
              <StatChip
                label="Card"
                value={payload.variant.toUpperCase()}
                dark={!isPaper}
              />
              <StatChip
                label="CTA"
                value={payload.cta || "View workflow"}
                dark={!isPaper}
              />
            </>
          )}
        </div>
      </div>
    </div>
  );
}

function ProductCard({ payload, mode = "product" }) {
  const isGrid = mode === "grid";

  return (
    <div
      style={{
        ...cardFrame,
        backgroundColor: palette.bg,
        padding: "36px",
        alignItems: "center",
        justifyContent: "center",
      }}
    >
      <div
        style={{
          display: "flex",
          width: "100%",
          height: "100%",
          backgroundColor: palette.surface,
          borderRadius: 34,
          overflow: "hidden",
          boxShadow: "0 24px 72px rgba(17,17,17,0.12)",
          borderWidth: 1,
          borderStyle: "solid",
          borderColor: palette.border,
        }}
      >
        <div
          style={{
            flex: 1,
            display: "flex",
            flexDirection: "column",
            justifyContent: "space-between",
            backgroundImage: `linear-gradient(180deg, #f8fafc 0%, ${palette.bg} 100%)`,
            padding: "34px",
            gap: "18px",
          }}
        >
          {monoPill(payload.eyebrow || payload.page.replaceAll("_", " "), {
            backgroundColor: "rgba(109,40,217,0.1)",
            borderColor: "rgba(109,40,217,0.16)",
            color: palette.violet,
          })}
          <div
            style={{ display: "flex", flexDirection: "column", gap: "16px" }}
          >
            <div
              style={{
                display: "flex",
                alignItems: "center",
                justifyContent: "center",
                borderRadius: 28,
                minHeight: 210,
                backgroundImage: isGrid
                  ? "linear-gradient(135deg, rgba(196,248,42,0.18) 0%, rgba(109,40,217,0.08) 100%)"
                  : "linear-gradient(135deg, rgba(59,130,246,0.16) 0%, rgba(196,248,42,0.22) 100%)",
                borderWidth: 1,
                borderStyle: "solid",
                borderColor: "rgba(17,17,17,0.06)",
              }}
            >
              <div
                style={{
                  display: "flex",
                  flexDirection: "column",
                  gap: "12px",
                  width: "82%",
                }}
              >
                <StatChip
                  label={isGrid ? "Toolkit" : "Margin"}
                  value={isGrid ? "Focused utilities" : "Profit / site"}
                />
                <StatChip
                  label={isGrid ? "Workflow" : "Offer"}
                  value={
                    isGrid ? "Tight outputs" : payload.cta || "Scale the system"
                  }
                />
              </div>
            </div>
          </div>
        </div>

        <div
          style={{
            flex: 1,
            display: "flex",
            flexDirection: "column",
            justifyContent: "center",
            padding: "46px 54px",
            gap: "22px",
          }}
        >
          <span
            style={{
              fontFamily: "Space Mono",
              fontSize: 18,
              fontWeight: 700,
              color: "#2563eb",
              textTransform: "uppercase",
              letterSpacing: "0.14em",
            }}
          >
            {payload.site}
          </span>
          <span
            style={{
              fontFamily: "Space Grotesk",
              fontSize: 68,
              fontWeight: 700,
              color: palette.ink,
              lineHeight: 1.02,
              letterSpacing: "-0.04em",
            }}
          >
            {payload.title}
          </span>
          <span
            style={{
              fontFamily: "Manrope",
              fontSize: 30,
              color: palette.muted,
              lineHeight: 1.45,
            }}
          >
            {payload.description}
          </span>
          <div style={{ display: "flex", gap: "14px", marginTop: "8px" }}>
            {monoPill(
              payload.meta || (isGrid ? "Micro tools" : "Agency economics"),
              {
                backgroundColor: "rgba(37,99,235,0.08)",
                borderColor: "rgba(37,99,235,0.16)",
                color: "#2563eb",
              },
            )}
            {payload.cta
              ? monoPill(payload.cta, {
                  backgroundColor: palette.lime,
                  borderColor: palette.lime,
                  color: palette.ink,
                })
              : null}
          </div>
        </div>
      </div>
    </div>
  );
}

function BlogPostCard({ payload }) {
  return (
    <div
      style={{
        ...cardFrame,
        flexDirection: "column",
        justifyContent: "space-between",
        padding: "56px",
        color: "#ffffff",
        backgroundImage:
          "linear-gradient(135deg, #111827 0%, #0f172a 46%, #000000 100%)",
      }}
    >
      <Glow top={-100} right={-60} size={280} color="rgba(59,130,246,0.26)" />
      <Glow bottom={-120} left={-40} size={320} color="rgba(196,248,42,0.18)" />
      <div
        style={{
          display: "flex",
          justifyContent: "space-between",
          alignItems: "flex-start",
        }}
      >
        {monoPill(payload.eyebrow || "Blog post", {
          backgroundColor: "rgba(59,130,246,0.16)",
          borderColor: "rgba(59,130,246,0.24)",
          color: "#93c5fd",
        })}
        <div
          style={{
            fontFamily: "Space Mono",
            fontSize: 17,
            fontWeight: 700,
            letterSpacing: "0.14em",
            textTransform: "uppercase",
            color: "rgba(255,255,255,0.5)",
          }}
        >
          {payload.site}
        </div>
      </div>

      <div
        style={{
          display: "flex",
          flexDirection: "column",
          gap: "24px",
          width: "84%",
        }}
      >
        <div style={{ ...titleStyle, fontSize: 84 }}>{payload.title}</div>
        <div style={bodyStyle}>{payload.description}</div>
      </div>

      <div
        style={{
          display: "flex",
          alignItems: "center",
          justifyContent: "space-between",
        }}
      >
        <div style={{ display: "flex", alignItems: "center", gap: "20px" }}>
          <div
            style={{
              display: "flex",
              width: 84,
              height: 84,
              borderRadius: "999px",
              alignItems: "center",
              justifyContent: "center",
              backgroundColor: "rgba(255,255,255,0.08)",
              borderWidth: 2,
              borderStyle: "solid",
              borderColor: "rgba(255,255,255,0.12)",
              fontFamily: "Space Grotesk",
              fontSize: 30,
              fontWeight: 700,
            }}
          >
            AI
          </div>
          <div style={{ display: "flex", flexDirection: "column", gap: "6px" }}>
            <span
              style={{
                fontFamily: "Manrope",
                fontSize: 30,
                fontWeight: 700,
                color: "#ffffff",
              }}
            >
              {payload.site}
            </span>
            <span
              style={{
                fontFamily: "Space Mono",
                fontSize: 18,
                fontWeight: 700,
                letterSpacing: "0.14em",
                textTransform: "uppercase",
                color: "rgba(255,255,255,0.52)",
              }}
            >
              {payload.meta || "Long-form system note"}
            </span>
          </div>
        </div>
        {payload.cta
          ? monoPill(payload.cta, {
              backgroundColor: palette.lime,
              borderColor: palette.lime,
              color: palette.ink,
            })
          : null}
      </div>
    </div>
  );
}

function OrganicThemeCard({ payload }) {
  return (
    <div
      style={{
        ...cardFrame,
        backgroundColor: "#faf8f5",
        padding: "34px",
        color: "#2d2d2d",
      }}
    >
      <div
        style={{
          ...fill,
          display: "flex",
          flexDirection: "column",
          borderRadius: 34,
          overflow: "hidden",
          borderWidth: 1,
          borderStyle: "solid",
          borderColor: "#e8e4df",
          backgroundColor: "#ffffff",
          boxShadow: "0 20px 56px rgba(45,45,45,0.08)",
        }}
      >
        <div
          style={{
            display: "flex",
            alignItems: "center",
            justifyContent: "space-between",
            padding: "22px 28px",
            borderBottomWidth: 1,
            borderBottomStyle: "solid",
            borderBottomColor: "#e8e4df",
          }}
        >
          <span
            style={{
              fontFamily: "Fraunces",
              fontSize: 30,
              fontWeight: 600,
              color: "#2d2d2d",
            }}
          >
            {payload.site}
          </span>
          {monoPill(payload.eyebrow || "Organic Theme", {
            backgroundColor: "#eef3ef",
            borderColor: "#d5dfd7",
            color: "#3d5a45",
          })}
        </div>

        <div
          style={{
            flex: 1,
            display: "flex",
            gap: "30px",
            padding: "34px 30px 30px",
          }}
        >
          <div
            style={{
              width: "62%",
              display: "flex",
              flexDirection: "column",
              justifyContent: "space-between",
            }}
          >
            <div
              style={{ display: "flex", flexDirection: "column", gap: "18px" }}
            >
              <span
                style={{
                  fontFamily: "Space Mono",
                  fontSize: 16,
                  fontWeight: 700,
                  letterSpacing: "0.16em",
                  textTransform: "uppercase",
                  color: "#7c9082",
                }}
              >
                {payload.meta || "Editorial preview"}
              </span>
              <div
                style={{
                  fontFamily: "Fraunces",
                  fontSize: 74,
                  fontWeight: 600,
                  lineHeight: 1.04,
                  letterSpacing: "-0.04em",
                  color: "#2d2d2d",
                  textWrap: "balance",
                }}
              >
                {payload.title}
              </div>
              <div
                style={{
                  fontFamily: "Inter",
                  fontSize: 29,
                  lineHeight: 1.45,
                  color: "#6a6a6a",
                }}
              >
                {payload.description}
              </div>
            </div>

            <div style={{ display: "flex", gap: "14px" }}>
              {monoPill(payload.cta || "Subscribe", {
                backgroundColor: "#3d5a45",
                borderColor: "#3d5a45",
                color: "#ffffff",
              })}
              {monoPill(payload.page.replaceAll("-", " "), {
                backgroundColor: "#f5f3ef",
                borderColor: "#e8e4df",
                color: "#5e7264",
              })}
            </div>
          </div>

          <div
            style={{
              width: "38%",
              display: "flex",
              flexDirection: "column",
              gap: "16px",
            }}
          >
            <div
              style={{
                display: "flex",
                flexDirection: "column",
                gap: "10px",
                padding: "22px",
                borderRadius: 24,
                backgroundColor: "#faf8f5",
                borderWidth: 1,
                borderStyle: "solid",
                borderColor: "#e8e4df",
              }}
            >
              <span
                style={{
                  fontFamily: "Space Mono",
                  fontSize: 15,
                  fontWeight: 700,
                  letterSpacing: "0.14em",
                  textTransform: "uppercase",
                  color: "#7c9082",
                }}
              >
                Featured story
              </span>
              <span
                style={{
                  fontFamily: "Fraunces",
                  fontSize: 34,
                  fontWeight: 600,
                  lineHeight: 1.15,
                }}
              >
                Warm cream editorial framing for client blogs.
              </span>
            </div>
            <div
              style={{ display: "flex", flexDirection: "column", gap: "12px" }}
            >
              <StatChip label="Palette" value="Sage + Cream" />
              <StatChip label="Tone" value="Editorial" />
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}

function HighwayThemeCard({ payload }) {
  return (
    <div
      style={{
        ...cardFrame,
        backgroundColor: "#0d1117",
        padding: "26px",
        color: "#f0f6fc",
      }}
    >
      <div
        style={{
          ...fill,
          display: "flex",
          flexDirection: "column",
          borderRadius: 28,
          overflow: "hidden",
          borderWidth: 1,
          borderStyle: "solid",
          borderColor: "#30363d",
          backgroundColor: "#161b22",
        }}
      >
        <div
          style={{
            display: "flex",
            alignItems: "center",
            gap: "16px",
            padding: "18px 22px",
            borderBottomWidth: 1,
            borderBottomStyle: "solid",
            borderBottomColor: "#30363d",
            backgroundColor: "#161b22",
          }}
        >
          <div
            style={{
              display: "flex",
              width: 34,
              height: 34,
              borderRadius: 8,
              backgroundColor: palette.orange,
              alignItems: "center",
              justifyContent: "center",
              color: "#ffffff",
              fontFamily: "Inter",
              fontSize: 18,
              fontWeight: 800,
            }}
          >
            {payload.site.slice(0, 1).toUpperCase()}
          </div>
          <span
            style={{
              fontFamily: "Inter",
              fontSize: 24,
              fontWeight: 700,
              color: "#f0f6fc",
            }}
          >
            {payload.site}
          </span>
          <div style={{ flexGrow: 1 }} />
          {monoPill(payload.eyebrow || "Highway Theme", {
            backgroundColor: "rgba(249,115,22,0.14)",
            borderColor: "rgba(249,115,22,0.28)",
            color: palette.orange,
          })}
        </div>

        <div style={{ flex: 1, display: "flex" }}>
          <div
            style={{
              width: "18%",
              display: "flex",
              flexDirection: "column",
              gap: "14px",
              padding: "24px 18px",
              borderRightWidth: 1,
              borderRightStyle: "solid",
              borderRightColor: "#30363d",
              backgroundColor: "#0d1117",
            }}
          >
            {monoPill("Navigate", {
              backgroundColor: "#21262d",
              borderColor: "#30363d",
              color: "#8b949e",
            })}
            {monoPill("Latest", {
              backgroundColor: "rgba(249,115,22,0.14)",
              borderColor: "rgba(249,115,22,0.28)",
              color: palette.orange,
            })}
            {monoPill("Featured", {
              backgroundColor: "#21262d",
              borderColor: "#30363d",
              color: "#8b949e",
            })}
          </div>

          <div
            style={{
              width: "52%",
              display: "flex",
              flexDirection: "column",
              justifyContent: "space-between",
              padding: "30px 28px",
              gap: "20px",
            }}
          >
            <div
              style={{ display: "flex", flexDirection: "column", gap: "16px" }}
            >
              <span
                style={{
                  fontFamily: "Space Mono",
                  fontSize: 16,
                  fontWeight: 700,
                  letterSpacing: "0.16em",
                  textTransform: "uppercase",
                  color: "#8b949e",
                }}
              >
                {payload.meta || "Fast-moving editorial"}
              </span>
              <div
                style={{
                  fontFamily: "Inter",
                  fontSize: 70,
                  fontWeight: 800,
                  lineHeight: 1.02,
                  letterSpacing: "-0.04em",
                  color: "#f0f6fc",
                  textWrap: "balance",
                }}
              >
                {payload.title}
              </div>
              <div
                style={{
                  fontFamily: "Inter",
                  fontSize: 28,
                  lineHeight: 1.45,
                  color: "#8b949e",
                }}
              >
                {payload.description}
              </div>
            </div>

            <div style={{ display: "flex", gap: "14px" }}>
              {monoPill(payload.cta || "Subscribe", {
                backgroundColor: palette.orange,
                borderColor: palette.orange,
                color: "#ffffff",
              })}
              {monoPill(payload.page.replaceAll("-", " "), {
                backgroundColor: "#21262d",
                borderColor: "#30363d",
                color: "#8b949e",
              })}
            </div>
          </div>

          <div
            style={{
              width: "30%",
              display: "flex",
              flexDirection: "column",
              gap: "14px",
              padding: "24px 20px",
              borderLeftWidth: 1,
              borderLeftStyle: "solid",
              borderLeftColor: "#30363d",
              backgroundColor: "#0d1117",
            }}
          >
            <StatChip label="Accent" value="Orange" dark />
            <StatChip label="Layout" value="3-column" dark />
            <StatChip label="Surface" value="GitHub-dark" dark />
          </div>
        </div>
      </div>
    </div>
  );
}

export function renderOgCard(payload, cardVariant) {
  switch (cardVariant) {
    case "landing":
      return <LandingCard payload={payload} />;

    case "docs":
      return <DocsCard payload={payload} tone="dark" />;

    case "comparison":
      return <DocsCard payload={payload} tone="comparison" />;

    case "paper":
      return <DocsCard payload={payload} tone="paper" />;

    case "product":
      return <ProductCard payload={payload} mode="product" />;

    case "grid":
      return <ProductCard payload={payload} mode="grid" />;

    case "blog-post":
      return <BlogPostCard payload={payload} />;

    case "organic-theme":
      return <OrganicThemeCard payload={payload} />;

    case "highway-theme":
      return <HighwayThemeCard payload={payload} />;

    default:
      throw new Error(`unsupported OG card variant: ${cardVariant}`);
  }
}

const fontBufferCache = new Map();

const FONT_SOURCES = {
  manrope: {
    name: "Manrope",
    style: "normal",
    weight: 400,
    url: "https://raw.githubusercontent.com/google/fonts/main/ofl/manrope/Manrope%5Bwght%5D.ttf",
  },
  spaceGrotesk: {
    name: "Space Grotesk",
    style: "normal",
    weight: 700,
    url: "https://raw.githubusercontent.com/google/fonts/main/ofl/spacegrotesk/SpaceGrotesk%5Bwght%5D.ttf",
  },
  spaceMonoRegular: {
    name: "Space Mono",
    style: "normal",
    weight: 400,
    url: "https://raw.githubusercontent.com/google/fonts/main/ofl/spacemono/SpaceMono-Regular.ttf",
  },
  spaceMonoBold: {
    name: "Space Mono",
    style: "normal",
    weight: 700,
    url: "https://raw.githubusercontent.com/google/fonts/main/ofl/spacemono/SpaceMono-Bold.ttf",
  },
  fraunces: {
    name: "Fraunces",
    style: "normal",
    weight: 600,
    url: "https://raw.githubusercontent.com/google/fonts/main/ofl/fraunces/Fraunces%5BSOFT%2CWONK%2Copsz%2Cwght%5D.ttf",
  },
  inter: {
    name: "Inter",
    style: "normal",
    weight: 500,
    url: "https://raw.githubusercontent.com/google/fonts/main/ofl/inter/Inter%5Bopsz%2Cwght%5D.ttf",
  },
};

const FONT_FAMILIES_BY_CARD = {
  landing: ["spaceGrotesk", "spaceMonoRegular", "spaceMonoBold", "manrope"],
  docs: ["spaceGrotesk", "spaceMonoRegular", "spaceMonoBold", "manrope"],
  product: ["spaceGrotesk", "spaceMonoRegular", "manrope"],
  grid: ["spaceGrotesk", "spaceMonoRegular", "manrope"],
  comparison: ["spaceGrotesk", "spaceMonoRegular", "spaceMonoBold", "manrope"],
  paper: ["spaceGrotesk", "spaceMonoRegular", "manrope"],
  "blog-post": ["spaceGrotesk", "spaceMonoRegular", "manrope"],
  "organic-theme": ["fraunces", "inter", "spaceMonoRegular"],
  "highway-theme": ["inter", "spaceMonoRegular", "spaceMonoBold"],
};

const fetchFontBuffer = async (url) => {
  if (!fontBufferCache.has(url)) {
    fontBufferCache.set(
      url,
      fetch(url).then(async (response) => {
        if (!response.ok) {
          throw new Error(`failed to load font: ${url}`);
        }

        return response.arrayBuffer();
      }),
    );
  }

  return fontBufferCache.get(url);
};

export async function loadFonts(cardVariant) {
  const fontKeys = FONT_FAMILIES_BY_CARD[cardVariant];

  if (!fontKeys) {
    throw new Error(`unsupported OG font pack: ${cardVariant}`);
  }

  return Promise.all(
    fontKeys.map(async (fontKey) => {
      const font = FONT_SOURCES[fontKey];

      if (!font) {
        throw new Error(`missing font source: ${fontKey}`);
      }

      return {
        name: font.name,
        style: font.style,
        weight: font.weight,
        data: await fetchFontBuffer(font.url),
      };
    }),
  );
}

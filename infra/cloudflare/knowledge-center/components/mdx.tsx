import type { ComponentProps } from "react";

import defaultMdxComponents from "fumadocs-ui/mdx";
import { ImageZoom } from "fumadocs-ui/components/image-zoom";

import { resolveScreenshotDimensions } from "@/lib/help-center-screenshot";

type ZoomImageProps = Omit<ComponentProps<"img">, "src"> & {
  src?: string;
};

type ScreenshotProps = Omit<ComponentProps<"img">, "src"> & {
  src: string;
  width?: number;
  height?: number;
  caption?: string;
};

export function Screenshot({ caption, alt, src, ...props }: ScreenshotProps) {
  const { width, height, ...rest } = props;
  const screenshotDimensions = resolveScreenshotDimensions(width, height);

  return (
    <figure className="hc-screenshot">
      <ImageZoom
        alt={alt ?? ""}
        className="hc-screenshot__image"
        src={src}
        width={screenshotDimensions.width}
        height={screenshotDimensions.height}
        {...rest}
      />
      {caption ? <figcaption>{caption}</figcaption> : null}
    </figure>
  );
}

export function getMDXComponents() {
  return {
    ...defaultMdxComponents,
    Screenshot,
  };
}

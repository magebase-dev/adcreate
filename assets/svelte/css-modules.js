export function createClassName(styles) {
  return (value) =>
    String(value)
      .split(/\s+/)
      .filter(Boolean)
      .map((name) => styles[name] ?? name)
      .join(" ");
}

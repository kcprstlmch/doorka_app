export type Point = [number, number];
export function valid(points: Point[]) {
  return (
    Array.isArray(points) &&
    points.length >= 2 &&
    points.length <= 25 &&
    points.every(
      (p) =>
        Array.isArray(p) &&
        p.length === 2 &&
        p.every(Number.isFinite) &&
        Math.abs(p[0]) <= 180 &&
        Math.abs(p[1]) <= 90,
    )
  );
}

// Keep the departure fixed. Only accept swaps that reduce total driving time.
export function improve(order: number[], times: number[][]) {
  if (
    times.length !== order.length ||
    times.some(
      (row) =>
        row.length !== order.length ||
        row.some((t) => !Number.isFinite(t) || t < 0),
    )
  )
    throw Error("Incomplete matrix");
  const cost = () =>
    order.reduce((sum, id, i) => (i ? sum + times[order[i - 1]][id] : sum), 0);
  let best = cost();
  for (let pass = 0; pass < order.length; pass++) {
    const before = best;
    for (let i = 1; i < order.length; i++) {
      for (let j = i + 1; j < order.length; j++) {
        [order[i], order[j]] = [order[j], order[i]];
        const next = cost();
        if (next < best) best = next;
        else [order[i], order[j]] = [order[j], order[i]];
      }
    }
    if (before === best) break;
  }
}

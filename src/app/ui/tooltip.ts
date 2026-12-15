/**
 * The hover tooltip (Step163, out of `ui.ts`): positioned at the pointer,
 * hidden unless a cell has something to say. A plain div — no focus, no
 * announcement, because it repeats what the pointer already points at.
 */

export function createTooltip(root: HTMLElement): (
  text: string | null,
  clientX?: number,
  clientY?: number,
) => void {
  const tooltip = document.createElement("div");
  tooltip.className = "nova-tooltip";
  tooltip.hidden = true;
  root.appendChild(tooltip);

  return (text, clientX, clientY): void => {
    if (!text || clientX === undefined || clientY === undefined) {
      tooltip.hidden = true;
      return;
    }
    tooltip.textContent = text;
    tooltip.hidden = false;
    // Step191 bis (lisibilité) : le survol restait collé au pointeur et
    // sortait de la fenêtre près du bord droit. On le mesure et on le ramène
    // dans la fenêtre, marge de 8 px.
    const margin = 8;
    const width = tooltip.offsetWidth;
    const height = tooltip.offsetHeight;
    const left = Math.max(margin, Math.min(clientX + 14, window.innerWidth - width - margin));
    const top = Math.max(margin, Math.min(clientY + 14, window.innerHeight - height - margin));
    tooltip.style.left = `${left}px`;
    tooltip.style.top = `${top}px`;
  };
}

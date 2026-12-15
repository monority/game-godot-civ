import * as THREE from "three";

/**
 * Le chantier visible (lot 2 de la tranche verticale âge 1) : un échafaudage
 * en bois clair autour du bâtiment fantôme, et un ouvrier qui frappe dès que
 * la loi donne un manœuvre au chantier. Aucun état de simulation ici : le
 * rendu lit `mannedSiteIds` et n'écrit rien.
 */

const SCAFFOLD_COLOR = 0xc98f3a;
const WORKER_BODY = 0x5ec8f2;
const WORKER_HELMET = 0xffd43b;
const WORKER_SKIN = 0xd9a066;
const WORKER_TOOL = 0x8d99ae;
const WORKER_LEGS = 0x233044;

function box(
  width: number,
  height: number,
  depth: number,
  color: number,
  x: number,
  y: number,
  z: number,
): THREE.Mesh {
  const mesh = new THREE.Mesh(
    new THREE.BoxGeometry(width, height, depth),
    new THREE.MeshLambertMaterial({ color }),
  );
  mesh.position.set(x, y, z);
  return mesh;
}

/** Quatre poteaux et deux rangées de lisses : un chantier se lit à toute échelle. */
export function siteScaffold(): THREE.Group {
  const group = new THREE.Group();
  for (const sx of [-0.38, 0.38]) {
    for (const sz of [-0.38, 0.38]) {
      group.add(box(0.055, 0.62, 0.055, SCAFFOLD_COLOR, sx, 0.31, sz));
    }
  }
  for (const sz of [-0.38, 0.38]) {
    for (const y of [0.28, 0.5]) {
      group.add(box(0.82, 0.05, 0.05, SCAFFOLD_COLOR, 0, y, sz));
    }
  }
  for (const sx of [-0.38, 0.38]) {
    for (const y of [0.28, 0.5]) {
      group.add(box(0.05, 0.05, 0.82, SCAFFOLD_COLOR, sx, y, 0));
    }
  }
  return group;
}

/** Ce que le rendu garde à animer pour un ouvrier (dans `userData.worker`). */
export interface SiteWorkerHandle {
  arm: THREE.Group;
  phase: number;
  baseY: number;
}

/**
 * Un petit ouvrier lisible au zoom de jeu : casque jaune, corps clair, marteau
 * au bout d'un bras pivotant. `phase` décale les ouvriers pour qu'ils ne
 * frappent pas tous en même temps. La poignée d'animation vit dans
 * `group.userData.worker`.
 */
export function siteWorker(phase: number): THREE.Group {
  const group = new THREE.Group();
  group.scale.setScalar(1.3);
  group.add(box(0.11, 0.12, 0.08, WORKER_LEGS, 0, 0.06, 0));
  group.add(box(0.14, 0.16, 0.09, WORKER_BODY, 0, 0.2, 0));
  group.add(box(0.09, 0.09, 0.09, WORKER_SKIN, 0, 0.325, 0));
  group.add(box(0.12, 0.045, 0.12, WORKER_HELMET, 0, 0.385, 0));

  const arm = new THREE.Group();
  arm.position.set(0.09, 0.26, 0.02);
  arm.add(box(0.045, 0.14, 0.045, WORKER_BODY, 0, -0.07, 0));
  arm.add(box(0.025, 0.17, 0.025, WORKER_TOOL, 0, -0.15, 0.05));
  arm.add(box(0.11, 0.05, 0.05, WORKER_TOOL, 0, -0.23, 0.06));
  group.add(arm);

  const handle: SiteWorkerHandle = { arm, phase, baseY: 0 };
  group.userData.worker = handle;
  return group;
}

/** Le marteau monte et retombe ; le corps suit un peu. `seconds` = horloge d'affichage. */
export function animateSiteWorker(handle: SiteWorkerHandle, seconds: number): void {
  const beat = seconds * 6.4 + handle.phase;
  const lift = Math.max(0, Math.sin(beat));
  handle.arm.rotation.x = -0.35 - lift * 0.9;
  const body = handle.arm.parent;
  if (body) body.position.y = handle.baseY + lift * 0.03;
}

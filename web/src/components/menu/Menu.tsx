import "../../css/menu.css";
import { useNuiEvent, fetchNui } from "fivem-nui-react";
import { useEffect, useLayoutEffect, useRef, useState } from "react";
import { MenuData, MenuOption } from "../../types";

// Radial layout matching oxide-menu's RadialMenu.vue: items start on a circle and a
// force pass resolves pill/hub overlaps, so long labels never collide.
const MIN_RADIUS = 12; // vh
const PADDING = 1.5; // vh

interface Pos {
  x: number;
  y: number;
}

function solveLayout(
  elements: HTMLElement[],
  hubEl: HTMLElement | null,
  centerX: number,
  centerY: number,
): Pos[] {
  const count = elements.length;
  if (count === 0) return [];

  const vh = window.innerHeight / 100;
  const hubRect = hubEl ? hubEl.getBoundingClientRect() : { width: 0, height: 0 };
  const hub = {
    x: centerX,
    y: centerY,
    w: hubRect.width + PADDING * 2 * vh,
    h: hubRect.height + PADDING * 2 * vh,
  };

  const items = elements.map((el, i) => {
    const rect = el.getBoundingClientRect();
    const angle = ((360 / count) * i - 90) * (Math.PI / 180);
    const r = MIN_RADIUS * vh;
    return {
      x: centerX + Math.cos(angle) * r,
      y: centerY + Math.sin(angle) * r,
      w: rect.width + PADDING * vh,
      h: rect.height + PADDING * vh,
    };
  });

  const baseRadius = MIN_RADIUS * vh;

  for (let iter = 0; iter < 100; iter++) {
    let moved = false;

    for (let i = 0; i < count; i++) {
      let fx = 0;
      let fy = 0;
      const a = items[i];

      for (let j = 0; j < count; j++) {
        if (i === j) continue;
        const b = items[j];
        const overlapX = (a.w / 2 + b.w / 2) - Math.abs(a.x - b.x);
        const overlapY = (a.h / 2 + b.h / 2) - Math.abs(a.y - b.y);

        if (overlapX > 0 && overlapY > 0) {
          const dx = a.x - b.x || 0.1;
          const dy = a.y - b.y || 0.1;
          const dist = Math.sqrt(dx * dx + dy * dy) || 1;
          const push = Math.min(overlapX, overlapY) * 0.6;
          fx += (dx / dist) * push;
          fy += (dy / dist) * push;
          moved = true;
        }
      }

      const hubOverlapX = (a.w / 2 + hub.w / 2) - Math.abs(a.x - hub.x);
      const hubOverlapY = (a.h / 2 + hub.h / 2) - Math.abs(a.y - hub.y);
      if (hubOverlapX > 0 && hubOverlapY > 0) {
        const dx = a.x - hub.x || 0.1;
        const dy = a.y - hub.y || 0.1;
        const dist = Math.sqrt(dx * dx + dy * dy) || 1;
        const push = Math.min(hubOverlapX, hubOverlapY) * 0.8;
        fx += (dx / dist) * push;
        fy += (dy / dist) * push;
        moved = true;
      }

      const dx = a.x - centerX;
      const dy = a.y - centerY;
      const dist = Math.sqrt(dx * dx + dy * dy) || 1;
      const pull = Math.max(0, dist - baseRadius) * 0.04;
      fx -= (dx / dist) * pull;
      fy -= (dy / dist) * pull;

      a.x += fx;
      a.y += fy;
    }

    if (!moved) break;
  }

  return items.map((item) => ({
    x: item.x - centerX,
    y: item.y - centerY,
  }));
}

function Menu() {
  const [visible, setVisible] = useState(false);
  const [title, setTitle] = useState("");
  const [options, setOptions] = useState<MenuOption[]>([]);
  // Bumped on every openMenu so items remount and replay their pop-in animation.
  const [menuKey, setMenuKey] = useState(0);
  const [positions, setPositions] = useState<Pos[]>([]);
  const [layoutReady, setLayoutReady] = useState(false);

  const hubRef = useRef<HTMLDivElement>(null);
  const itemRefs = useRef<(HTMLDivElement | null)[]>([]);

  const back = options.find((option) => option.builtin === "goback");
  const items = options.filter((option) => option.builtin !== "goback");

  useNuiEvent<MenuData>("openMenu", (data) => {
    setOptions(data.options || []);
    setTitle((prev) => data.title ?? (data.keepPosition ? prev : ""));
    setMenuKey((key) => key + 1);
    setVisible(true);
  });

  useNuiEvent("closeMenu", () => {
    setVisible(false);
  });

  const close = () => {
    setVisible(false);
    fetchNui("closeMenu").catch(() => undefined);
  };

  const onSelect = (option: MenuOption) => {
    fetchNui("select", option).catch(() => undefined);
  };

  // Hub click / right-click / ESC: go back one level inside a sub-menu, else close.
  const backOrClose = () => {
    if (back) {
      onSelect(back);
    } else {
      close();
    }
  };

  const runLayout = () => {
    const els = itemRefs.current.filter(Boolean) as HTMLElement[];
    if (els.length === 0) {
      setPositions([]);
      return;
    }

    const cx = window.innerWidth / 2;
    const cy = window.innerHeight / 2;

    setPositions(solveLayout(els, hubRef.current, cx, cy));
    setLayoutReady(true);
  };

  useLayoutEffect(() => {
    if (!visible) return;
    itemRefs.current.length = items.length;
    setLayoutReady(false);
    runLayout();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [visible, menuKey, options]);

  useEffect(() => {
    if (!visible) return;

    const onKeyDown = (event: KeyboardEvent) => {
      if (event.key === "Escape" || event.key === "Backspace") {
        backOrClose();
      }
    };
    const onResize = () => runLayout();

    window.addEventListener("keydown", onKeyDown);
    window.addEventListener("resize", onResize);
    return () => {
      window.removeEventListener("keydown", onKeyDown);
      window.removeEventListener("resize", onResize);
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [visible, options]);

  if (!visible) return null;

  const getItemStyle = (index: number, option: MenuOption): React.CSSProperties => {
    const pos = positions[index];
    if (!pos) return { opacity: 0 };
    return {
      "--x": `${pos.x}px`,
      "--y": `${pos.y}px`,
      animationDelay: `${index * 30}ms`,
      ...(option.iconColor ? { "--icon-color": option.iconColor } : {}),
    } as React.CSSProperties;
  };

  return (
    <div
      className="radial_overlay"
      onClick={close}
      onContextMenu={(event) => {
        event.preventDefault();
        backOrClose();
      }}
    >
      <div
        ref={hubRef}
        className="action-hub action-hub-clickable"
        onClick={(event) => {
          event.stopPropagation();
          backOrClose();
        }}
      >
        {back && <i className="fa-solid fa-arrow-left action-hub-back-icon"></i>}
        <span className="action-hub-title">{title}</span>
      </div>

      {items.map((option, index) => (
        <div
          key={`${menuKey}_${index}`}
          ref={(el) => {
            itemRefs.current[index] = el;
          }}
          className={"action-item" + (layoutReady ? " action-item-ready" : "")}
          style={getItemStyle(index, option)}
          onClick={(event) => {
            event.stopPropagation();
            onSelect(option);
          }}
        >
          <i className={option.icon + " action-icon"}></i>
          <span className="action-label">{option.label}</span>
          {option.arrow && <i className="fa-solid fa-chevron-right action-arrow"></i>}
        </div>
      ))}
    </div>
  );
}

export default Menu;

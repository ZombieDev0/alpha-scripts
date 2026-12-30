/**
 * Alpha Interact - Unified Radial Menu & World Interaction Controller
 * Pure ES6+, high performance, zero external framework overhead.
 */

(function () {
    'use strict';

    // SVG Geometry Constants
    const INNER_RADIUS = 54;
    const OUTER_RADIUS = 180;
    const GAP_DEGREES = 4.5;

    // State Tracking
    const state = {
        isRadialOpen: false,
        items: [],
        highlightedIndex: -1,
        selectedItem: null,
    };

    // DOM Elements Cache
    const el = {
        // Radial Menu
        radialContainer: document.getElementById('radial-container'),
        radialWheel: document.getElementById('radial-wheel'),
        wheelSlicesGroup: document.getElementById('wheel-slices-group'),
        centerGlyph: document.getElementById('center-glyph'),
        radialPillTitle: document.getElementById('radial-pill-title'),
        radialPillSubtitle: document.getElementById('radial-pill-subtitle'),

        // World Target Prompt
        targetPrompt: document.getElementById('target-prompt'),
        targetKey: document.getElementById('target-key'),
        targetLabel: document.getElementById('target-label'),

        // Action State Pill
        actionStatePill: document.getElementById('action-state-pill'),
        actionTitle: document.getElementById('action-title'),
        actionHintsList: document.getElementById('action-hints-list'),
    };

    // Vector Icon Definitions (embedded clean SVG paths)
    const ICONS = {
        chat: '<path d="M20 2H4c-1.1 0-1.99.9-1.99 2L2 22l4-4h14c1.1 0 2-.9 2-2V4c0-1.1-.9-2-2-2zM6 9h12v2H6V9zm8 5H6v-2h8v2zm4-6H6V6h12v2z"/>',
        phone: '<path d="M17 1.01L7 1c-1.1 0-2 .9-2 2v18c0 1.1.9 2 2 2h10c1.1 0 2-.9 2-2V3c0-1.1-.9-1.99-2-1.99zM17 19H7V5h10v14z"/>',
        inventory: '<path d="M20 6h-4V4c0-1.11-.89-2-2-2h-4c-1.11 0-2 .89-2 2v2H4c-1.11 0-1.99.89-1.99 2L2 19c0 1.11.89 2 2 2h16c1.11 0 2-.89 2-2V8c0-1.11-.89-2-2-2zm-6 0h-4V4h4v2z"/>',
        emotes: '<path d="M11.99 2C6.47 2 2 6.48 2 12s4.47 10 9.99 10C17.52 22 22 17.52 22 12S17.52 2 11.99 2zM12 20c-4.42 0-8-3.58-8-8s3.58-8 8-8 8 3.58 8 8-3.58 8-8 8zm3.5-9c.83 0 1.5-.67 1.5-1.5S16.33 8 15.5 8 14 8.67 14 9.5s.67 1.5 1.5 1.5zm-7 0c.83 0 1.5-.67 1.5-1.5S9.33 8 8.5 8 7 8.67 7 9.5 7.67 11 8.5 11zm3.5 6.5c2.33 0 4.31-1.46 5.11-3.5H6.89c.8 2.04 2.78 3.5 5.11 3.5z"/>',
        tools: '<path d="M22.7 19l-9.1-9.1c.9-2.3.4-5-1.5-6.9-2-2-5-2.4-7.4-1.3L9 6 6 9 1.6 4.7C.4 7.1.9 10.1 2.9 12.1c1.9 1.9 4.6 2.4 6.9 1.5l9.1 9.1c.4.4 1 .4 1.4 0l2.3-2.3c.5-.4.5-1.1.1-1.4z"/>',
        default: '<path d="M12 2C6.48 2 2 6.48 2 12s4.48 10 10 10 10-4.48 10-10S17.52 2 12 2zm1 15h-2v-6h2v6zm0-8h-2V7h2v2z"/>'
    };

    // =========================================================================
    // Part A: Radial Wheel Math & Rendering
    // =========================================================================

    function polarToCartesian(centerX, centerY, radius, angleInDegrees) {
        const angleInRadians = (angleInDegrees - 90) * Math.PI / 180.0;
        return {
            x: centerX + (radius * Math.cos(angleInRadians)),
            y: centerY + (radius * Math.sin(angleInRadians))
        };
    }

    function describeArc(x, y, innerRadius, outerRadius, startAngle, endAngle) {
        const startOuter = polarToCartesian(x, y, outerRadius, endAngle);
        const endOuter = polarToCartesian(x, y, outerRadius, startAngle);
        const startInner = polarToCartesian(x, y, innerRadius, endAngle);
        const endInner = polarToCartesian(x, y, innerRadius, startAngle);

        const arcSweep = endAngle - startAngle <= 180 ? "0" : "1";

        return [
            "M", startOuter.x, startOuter.y,
            "A", outerRadius, outerRadius, 0, arcSweep, 0, endOuter.x, endOuter.y,
            "L", endInner.x, endInner.y,
            "A", innerRadius, innerRadius, 0, arcSweep, 1, startInner.x, startInner.y,
            "Z"
        ].join(" ");
    }

    function renderWheel(items) {
        el.wheelSlicesGroup.innerHTML = '';
        state.items = items;
        const total = items.length;
        if (total === 0) return;

        const sliceAngle = 360 / total;

        items.forEach((item, index) => {
            const startAngle = (index * sliceAngle) + (GAP_DEGREES / 2);
            const endAngle = ((index + 1) * sliceAngle) - (GAP_DEGREES / 2);

            const midAngle = (startAngle + endAngle) / 2;
            const midRadius = (INNER_RADIUS + OUTER_RADIUS) / 2;
            const centerPos = polarToCartesian(0, 0, midRadius, midAngle);

            // Group wrapper
            const group = document.createElementNS("http://www.w3.org/2000/svg", "g");
            group.setAttribute("class", "slice-group");
            group.setAttribute("data-index", index);

            // Slice arc path
            const path = document.createElementNS("http://www.w3.org/2000/svg", "path");
            path.setAttribute("d", describeArc(0, 0, INNER_RADIUS, OUTER_RADIUS, startAngle, endAngle));
            path.setAttribute("class", "wheel-slice");
            path.setAttribute("id", `slice-${index}`);

            // Icon SVG
            const iconSvg = document.createElementNS("http://www.w3.org/2000/svg", "svg");
            iconSvg.setAttribute("class", "slice-icon");
            iconSvg.setAttribute("x", centerPos.x - 12);
            iconSvg.setAttribute("y", centerPos.y - 18);
            iconSvg.setAttribute("width", 24);
            iconSvg.setAttribute("height", 24);
            iconSvg.setAttribute("viewBox", "0 0 24 24");
            iconSvg.innerHTML = ICONS[item.icon] || ICONS.default;

            // Text Label
            const text = document.createElementNS("http://www.w3.org/2000/svg", "text");
            text.setAttribute("x", centerPos.x);
            text.setAttribute("y", centerPos.y + 16);
            text.setAttribute("class", "slice-text");
            text.textContent = item.label;

            group.appendChild(path);
            group.appendChild(iconSvg);
            group.appendChild(text);

            // Mouse hover listener on individual slice
            group.addEventListener('mouseenter', () => {
                highlightSlice(index);
            });

            el.wheelSlicesGroup.appendChild(group);
        });
    }

    function highlightSlice(index) {
        if (index === state.highlightedIndex) return;

        const allGroups = el.wheelSlicesGroup.querySelectorAll('.slice-group');
        allGroups.forEach((g, i) => {
            const slice = g.querySelector('.wheel-slice');
            if (i === index) {
                g.classList.add('highlighted');
                if (slice) slice.classList.add('highlighted');
            } else {
                g.classList.remove('highlighted');
                if (slice) slice.classList.remove('highlighted');
            }
        });

        state.highlightedIndex = index;
        state.selectedItem = state.items[index] || null;

        // Send hover update to client
        fetch(`https://${GetParentResourceName()}/selectAction`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json; charset=UTF-8' },
            body: JSON.stringify({ item: state.selectedItem, execute: false })
        }).catch(() => {});
    }

    function clearHighlight() {
        const allGroups = el.wheelSlicesGroup.querySelectorAll('.slice-group');
        allGroups.forEach(g => {
            g.classList.remove('highlighted');
            const slice = g.querySelector('.wheel-slice');
            if (slice) slice.classList.remove('highlighted');
        });
        state.highlightedIndex = -1;
        state.selectedItem = null;
    }

    // Mouse movement angle detector around center of wheel
    el.radialWheel.addEventListener('mousemove', (e) => {
        const rect = el.radialWheel.getBoundingClientRect();
        const centerX = rect.left + rect.width / 2;
        const centerY = rect.top + rect.height / 2;

        const deltaX = e.clientX - centerX;
        const deltaY = e.clientY - centerY;
        const dist = Math.sqrt(deltaX * deltaX + deltaY * deltaY);

        if (dist < INNER_RADIUS - 10) {
            clearHighlight();
            return;
        }

        let angle = Math.atan2(deltaY, deltaX) * (180 / Math.PI) + 90;
        if (angle < 0) angle += 360;

        selectSliceByAngle(angle);
    });

    function selectSliceByAngle(angle) {
        if (!state.items || state.items.length === 0) return;
        const total = state.items.length;
        const sliceAngle = 360 / total;

        let index = Math.floor(angle / sliceAngle);
        if (index >= total) index = total - 1;
        if (index < 0) index = 0;

        highlightSlice(index);
    }

    // =========================================================================
    // Part B: Action State Pill Generator
    // =========================================================================

    function renderActionHints(hints) {
        el.actionHintsList.innerHTML = '';
        if (!hints || hints.length === 0) return;

        hints.forEach(h => {
            const item = document.createElement('div');
            item.className = 'hint-item';

            const badge = document.createElement('span');
            badge.className = 'hint-badge';
            badge.textContent = h.key;

            const label = document.createElement('span');
            label.className = 'hint-label';
            label.textContent = h.label;

            item.appendChild(badge);
            item.appendChild(label);
            el.actionHintsList.appendChild(item);
        });
    }

    // =========================================================================
    // NUI Message Dispatcher
    // =========================================================================

    window.addEventListener('message', (event) => {
        const data = event.data;
        if (!data || !data.action) return;

        switch (data.action) {
            // Part A: Radial Menu
            case 'openRadial':
                state.isRadialOpen = true;
                if (data.keyGlyph) el.centerGlyph.textContent = data.keyGlyph;
                if (data.pillTitle) el.radialPillTitle.textContent = data.pillTitle;
                if (data.pillSubtitle) el.radialPillSubtitle.textContent = data.pillSubtitle;
                renderWheel(data.items || []);
                el.radialContainer.classList.remove('hidden');
                break;

            case 'closeRadial':
                state.isRadialOpen = false;
                el.radialContainer.classList.add('hidden');

                if (data.execute && state.selectedItem) {
                    fetch(`https://${GetParentResourceName()}/selectAction`, {
                        method: 'POST',
                        headers: { 'Content-Type': 'application/json; charset=UTF-8' },
                        body: JSON.stringify({ item: state.selectedItem, execute: true })
                    }).catch(() => {});
                }
                clearHighlight();
                break;

            case 'stickMoved':
                if (state.isRadialOpen && typeof data.angle === 'number') {
                    selectSliceByAngle(data.angle);
                }
                break;

            // Part B: World Interactions Target Prompt
            case 'showTargetPrompt':
                if (data.visible) {
                    el.targetPrompt.style.left = `${data.x}%`;
                    el.targetPrompt.style.top = `${data.y}%`;
                    if (data.key) el.targetKey.textContent = data.key;
                    if (data.label) el.targetLabel.textContent = data.label;
                    el.targetPrompt.classList.remove('hidden');
                } else {
                    el.targetPrompt.classList.add('hidden');
                }
                break;

            case 'hideTargetPrompt':
                el.targetPrompt.classList.add('hidden');
                break;

            // Part B: Action State Bottom-Center Pill
            case 'showActionStatePill':
                if (data.title) el.actionTitle.textContent = data.title;
                renderActionHints(data.hints);
                el.actionStatePill.classList.remove('hidden');
                break;

            case 'hideActionStatePill':
                el.actionStatePill.classList.add('hidden');
                break;
        }
    });

})();


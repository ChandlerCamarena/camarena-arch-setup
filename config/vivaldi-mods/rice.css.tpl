/* =====================================================================
   RICE / VIVALDI UI MOD
   Rendered from ~/.config/hypr/theme.json by `vivaldi-rice.sh render`.
   Edit rice.css.tpl in the repo, never the rendered rice.css.

   Design language (same as the Quickshell BevelPanel):
     - flat fills, two-tone bevels instead of blur or soft shadows
       (top/left edge = *_light, bottom/right edge = *_dark)
     - hard offset drop shadows, no blur
     - coral = focus / active, cyan = selection, purple = labels
     - chunky stepped transitions for a pixel feel

   Selectors were checked against Vivaldi 8.0's own common.css. Vivaldi
   renames internals between releases; if a section stops applying,
   inspect the UI (vivaldi-rice.sh inspect) and fix the selector here.
   ===================================================================== */


/* ---------------------------------------------------------------------
   1. TOKENS
   Vivaldi's theme engine writes --color* inline on #browser, so every
   override needs !important. Rice tokens (--rice-*) are ours.
   --------------------------------------------------------------------- */
#browser {
  --colorBg:               #{{bg}} !important;
  --colorBgIntense:        #{{bg_surface}} !important;
  --colorBgDark:           #{{bg_float}} !important;
  --colorBgDarker:         #{{bg_dark}} !important;
  --colorBgLight:          #{{bg_surface}} !important;
  --colorBgLighter:        #{{bg_surface}} !important;
  --colorBgLightIntense:   #{{bg_surface}} !important;
  --colorBgAlpha:          #{{bg}}cc !important;
  --colorBgAlphaHeavy:     #{{bg}}e6 !important;
  --colorFg:               #{{fg}} !important;
  --colorFgIntense:        #{{fg}} !important;
  --colorFgAlpha:          #{{fg}}66 !important;
  --colorFgFaded:          #{{fg_dim}} !important;
  --colorFgFadedMore:      #{{fg_subtle}} !important;
  --colorFgFadedMost:      #{{fg_subtle}} !important;
  --colorAccentBg:         #{{coral}} !important;
  --colorAccentBgDark:     #{{coral_dim}} !important;
  --colorAccentFg:         #{{bg_dark}} !important;
  --colorHighlightBg:      #{{cyan}} !important;
  --colorHighlightBgDark:  #{{cyan_dim}} !important;
  --colorHighlightBgAlpha: #{{cyan}}33 !important;
  --colorHighlightFg:      #{{bg_dark}} !important;
  --colorBorder:           #{{bevel_raised_dark}} !important;
  --colorBorderSubtle:     #{{bg_surface}} !important;
  --colorBorderIntense:    #{{bevel_raised_light}} !important;
  --colorErrorBg:          #{{error}} !important;
  --colorSuccessBg:        #{{cyan}} !important;

  --radius:        {{layout_rounding}}px !important;
  --radiusHalf:    {{layout_rounding}}px !important;
  --radiusRounded: {{layout_rounding}}px !important;
  --radiusRound:   {{layout_rounding}}px !important;
  --radiusCap:     {{layout_rounding}}px !important;

  /* Rice tokens */
  --rice-font: "{{font_family}}", "{{font_icon_family}}", monospace;
  --rice-ui-font-size: calc({{font_size_base}}px - 2px);
  --rice-bevel: {{bevel_width}}px;
  --rice-bevel-sm: max(1px, calc({{bevel_width}}px / 2));
  --rice-hi:    #{{bevel_raised_light}};
  --rice-lo:    #{{bevel_raised_dark}};
  --rice-in-hi: #{{bevel_sunken_light}};
  --rice-in-lo: #{{bevel_sunken_dark}};
  --rice-shadow: #{{shadow}};

  --rice-raised:
    inset var(--rice-bevel) var(--rice-bevel) 0 var(--rice-hi),
    inset calc(var(--rice-bevel) * -1) calc(var(--rice-bevel) * -1) 0 var(--rice-lo);
  --rice-raised-sm:
    inset var(--rice-bevel-sm) var(--rice-bevel-sm) 0 var(--rice-hi),
    inset calc(var(--rice-bevel-sm) * -1) calc(var(--rice-bevel-sm) * -1) 0 var(--rice-lo);
  --rice-sunken:
    inset var(--rice-bevel) var(--rice-bevel) 0 var(--rice-in-hi),
    inset calc(var(--rice-bevel) * -1) calc(var(--rice-bevel) * -1) 0 var(--rice-in-lo);
  --rice-sunken-sm:
    inset var(--rice-bevel-sm) var(--rice-bevel-sm) 0 var(--rice-in-hi),
    inset calc(var(--rice-bevel-sm) * -1) calc(var(--rice-bevel-sm) * -1) 0 var(--rice-in-lo);

  /* Stepped easing: snaps in 3 frames instead of gliding. */
  --rice-step: 90ms steps(3, end);

  font-family: var(--rice-font) !important;
  accent-color: #{{coral}};
  background-color: #{{bg_dark}} !important;
}

/* Square (or rice-rounded) everything, including hardcoded radii. */
#browser *,
#browser *::before,
#browser *::after {
  border-radius: {{layout_rounding}}px !important;
}

#browser ::selection {
  background-color: #{{cyan}};
  color: #{{bg_dark}};
}

#browser :focus-visible {
  outline: 1px solid #{{coral}} !important;
  outline-offset: -1px;
}


/* ---------------------------------------------------------------------
   2. TAB BAR
   Darkest layer. Active tab is a raised bevel block with a coral cap.
   --------------------------------------------------------------------- */
#browser #tabs-tabbar-container,
#browser #tabs-container {
  background-color: #{{bg_float}} !important;
}

#browser .tab {
  color: #{{fg_dim}} !important;
  font-size: var(--rice-ui-font-size) !important;
  transition: background-color var(--rice-step), color var(--rice-step) !important;
}

#browser .tab .title {
  font-family: var(--rice-font) !important;
}

#browser .tab-wrapper:hover .tab:not(.active) {
  background-color: #{{bg_surface}}99 !important;
  color: #{{fg}} !important;
}

#browser .tab.active,
#browser.color-behind-tabs-on .tab.active.active,
#browser.unified-ui:not(.unified-ui-transparent) .tab.active.active,
.color-behind-tabs-off#browser .tab.active.insubstrip {
  background-color: #{{bg_surface}} !important;
  color: #{{fg}} !important;
  box-shadow:
    inset 0 2px 0 #{{coral}},
    var(--rice-raised-sm) !important;
}

/* Vivaldi's own selection/hover SVG fights the bevel, hide it. */
#browser .tab .svg-tab-selection {
  display: none !important;
}

#browser .tab .close:hover {
  color: #{{coral}} !important;
  background-color: transparent !important;
}


/* ---------------------------------------------------------------------
   3. TOOLBARS AND BUTTONS
   --------------------------------------------------------------------- */
#browser .toolbar-mainbar {
  background-color: #{{bg}} !important;
  border-bottom: 1px solid var(--rice-lo) !important;
}

#browser .button-toolbar > button,
#browser .ToolbarButton-Button {
  color: #{{fg_dim}} !important;
  transition: background-color var(--rice-step), color var(--rice-step) !important;
}

#browser .button-toolbar > button:hover,
#browser .ToolbarButton-Button:hover {
  color: #{{fg}} !important;
  background-color: #{{bg_surface}} !important;
  box-shadow: var(--rice-raised-sm) !important;
}

#browser .button-toolbar > button:active,
#browser .button-toolbar > button.button-pressed,
#browser .button-toolbar.button-pressed > button,
#browser .ToolbarButton-Button:active {
  color: #{{coral}} !important;
  background-color: #{{bg_float}} !important;
  box-shadow: var(--rice-sunken-sm) !important;
}


/* ---------------------------------------------------------------------
   4. ADDRESS + SEARCH FIELDS
   Sunken wells. Focus adds a 1px coral ring outside the bevel.
   --------------------------------------------------------------------- */
#browser .UrlBar-AddressField,
#browser .UrlBar-SearchField {
  background-color: #{{bg_dark}} !important;
  border: none !important;
  box-shadow: var(--rice-sunken-sm) !important;
  color: #{{fg}} !important;
  font-family: var(--rice-font) !important;
  font-size: var(--rice-ui-font-size) !important;
}

#browser .UrlBar-AddressField:focus-within,
#browser .UrlBar-SearchField:focus-within {
  box-shadow: var(--rice-sunken-sm), 0 0 0 1px #{{coral}} !important;
}

#browser .UrlBar-AddressField input,
#browser .UrlBar-SearchField input {
  color: #{{fg}} !important;
  caret-color: #{{coral}};
}

#browser .UrlFragment--Lowlight { color: #{{fg_subtle}} !important; }
#browser .UrlFragment--Highlight { color: #{{fg}} !important; }

/* Address bar dropdown */
#browser .OmniDropdown {
  background-color: #{{bg_float}} !important;
  border: none !important;
  box-shadow: var(--rice-raised), 4px 4px 0 var(--rice-shadow) !important;
}

#browser .OmniDropdown-Label {
  color: #{{purple}} !important;
  text-transform: uppercase;
  letter-spacing: 0.08em;
}

#browser .OmniLinkItem {
  color: #{{fg}} !important;
}

#browser .OmniLinkItem:not(.OmniLinkItem--Highlighted):hover {
  background-color: #{{bg_surface}}99 !important;
}

#browser .OmniLinkItem--Highlighted {
  background-color: #{{bg_surface}} !important;
  color: #{{fg}} !important;
  box-shadow: inset 3px 0 0 #{{coral}} !important;
}


/* ---------------------------------------------------------------------
   5. PANELS, STATUS BAR, PAGE AREA
   --------------------------------------------------------------------- */
#browser #switch {
  background-color: #{{bg_dark}} !important;
}

#browser #panels-container,
#browser .panel-group {
  background-color: #{{bg_float}} !important;
}

#browser #panels-container.left  { border-right: 1px solid var(--rice-lo) !important; }
#browser #panels-container.right { border-left:  1px solid var(--rice-lo) !important; }

#browser .toolbar-statusbar {
  background-color: #{{bg_dark}} !important;
  color: #{{fg_dim}} !important;
  border-top: 1px solid var(--rice-lo) !important;
}

/* Gaps between tiled tabs show the darkest layer, like Hyprland gaps. */
#browser #webpage-stack {
  background-color: #{{bg_dark}} !important;
}


/* ---------------------------------------------------------------------
   6. POPUPS, MENUS, TOOLTIPS, DIALOGS
   Raised panel + hard offset shadow (no blur).
   --------------------------------------------------------------------- */
#browser .menu,
#browser .button-popup,
#browser .TabButtonPopup,
#browser .WorkspacePopup,
#browser .extension-popup,
#browser .permission-popup,
#browser .dialog-content {
  background-color: #{{bg_float}} !important;
  color: #{{fg}} !important;
  border: none !important;
  box-shadow: var(--rice-raised), 4px 4px 0 var(--rice-shadow) !important;
}

#browser #vivaldi-tooltip .tooltip .tooltip-item {
  background-color: #{{bg_float}} !important;
  color: #{{fg}} !important;
  border: none !important;
  box-shadow: var(--rice-raised-sm), 3px 3px 0 var(--rice-shadow) !important;
  font-family: var(--rice-font) !important;
}

#browser .find-in-page {
  background-color: #{{bg_float}} !important;
  border-top: 1px solid var(--rice-lo) !important;
}

#browser .find-in-page input {
  background-color: #{{bg_dark}} !important;
  box-shadow: var(--rice-sunken-sm) !important;
  border: none !important;
  color: #{{fg}} !important;
}


/* ---------------------------------------------------------------------
   7. QUICK COMMANDS (F2)
   Styled as the in-browser twin of rofi.
   --------------------------------------------------------------------- */
#browser .quick-command-container {
  background-color: #{{bg_float}} !important;
  border: none !important;
  box-shadow: var(--rice-raised), 6px 6px 0 var(--rice-shadow) !important;
  padding: var(--rice-bevel) !important;
}

#browser .quick-command-container .quick-command-search {
  background-color: #{{bg_dark}} !important;
  box-shadow: var(--rice-sunken-sm) !important;
  border: none !important;
  color: #{{fg}} !important;
  caret-color: #{{coral}};
  font-family: var(--rice-font) !important;
}

#browser .quick-command-container .quick-command-sectionheader {
  color: #{{purple}} !important;
  text-transform: uppercase;
  letter-spacing: 0.08em;
}

#browser .quick-command-container .quick-command {
  color: #{{fg}} !important;
}

#browser .quick-command-container .quick-command-url,
#browser .quick-command-container .quick-command-timestamp {
  color: #{{fg_dim}} !important;
}

/* The #browser id outranks Vivaldi's .hasfocus/.isblurred class chains. */
#browser .quick-command-container .quick-commands .quick-command[data-selected] {
  background-color: #{{bg_surface}} !important;
  color: #{{fg}} !important;
  box-shadow: inset 3px 0 0 #{{coral}} !important;
}

#browser .quick-command-container .quick-commands .quick-command[data-selected] .quick-command-url,
#browser .quick-command-container .quick-commands .quick-command[data-selected] .quick-command-timestamp {
  color: #{{cyan}} !important;
}


/* ---------------------------------------------------------------------
   8. START PAGE
   Pure-CSS city pop sunset built from the palette, so every rice gets
   its own: hard-edged accent sun, gradient sky, CRT scanlines.
   --------------------------------------------------------------------- */
#browser .startpage {
  background-color: #{{bg}} !important;
  background-image:
    repeating-linear-gradient(to bottom,
      transparent 0 2px,
      #{{bg_dark}}2e 2px 3px),
    radial-gradient(circle at 76% 34%,
      #{{coral}} 0 11vmin,
      #{{coral}}00 11.15vmin),
    radial-gradient(circle at 76% 34%,
      #{{coral}}22 0 18vmin,
      transparent 18.2vmin),
    linear-gradient(to bottom,
      #{{bg_dark}} 0%,
      #{{bg}} 55%,
      #{{bg_surface}} 100%) !important;
  background-attachment: fixed !important;
}

#browser .button-startpage {
  color: #{{fg_dim}} !important;
  font-family: var(--rice-font) !important;
}

#browser .button-startpage.active {
  color: #{{coral}} !important;
  box-shadow: inset 0 -2px 0 #{{coral}} !important;
}

#browser .SpeedDial {
  background-color: #{{bg_surface}} !important;
  border: none !important;
  box-shadow: var(--rice-raised) !important;
  transition: transform var(--rice-step), box-shadow var(--rice-step) !important;
}

#browser .SpeedDial:hover,
#browser .SpeedDials-Wrapper .SpeedDial:focus {
  transform: translate(-2px, -2px);
  box-shadow: var(--rice-raised), 5px 5px 0 #{{coral}} !important;
}

#browser .SpeedDial > .thumbnail-title {
  background-color: #{{bg_float}} !important;
  color: #{{fg}} !important;
  font-family: var(--rice-font) !important;
  font-size: var(--rice-ui-font-size) !important;
}


/* ---------------------------------------------------------------------
   9. SETTINGS PAGE
   --------------------------------------------------------------------- */
#browser .vivaldi-settings h2 {
  color: #{{coral}} !important;
  letter-spacing: 0.08em;
}

#browser .vivaldi-settings input[type="text"],
#browser .vivaldi-settings input[type="search"],
#browser .vivaldi-settings select {
  background-color: #{{bg_dark}} !important;
  box-shadow: var(--rice-sunken-sm) !important;
  border: none !important;
  color: #{{fg}} !important;
}


/* ---------------------------------------------------------------------
   10. SCROLLBARS (browser UI only; web pages are Dark Reader's job)
   --------------------------------------------------------------------- */
#browser ::-webkit-scrollbar {
  width: 8px;
  height: 8px;
  background-color: #{{bg_dark}};
}

#browser ::-webkit-scrollbar-thumb {
  background-color: #{{fg_subtle}};
}

#browser ::-webkit-scrollbar-thumb:hover {
  background-color: #{{purple}};
}

#browser ::-webkit-scrollbar-button {
  display: none;
}


/* ---------------------------------------------------------------------
   11. ACCESSIBILITY
   --------------------------------------------------------------------- */
@media (prefers-reduced-motion: reduce) {
  #browser * {
    transition: none !important;
  }
  #browser .SpeedDial:hover {
    transform: none;
  }
}

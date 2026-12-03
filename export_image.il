;; =============================================================================
;; export_image.il
;; Cadence Virtuoso IC6.1.8 SKILL utility to export schematics, symbols, or
;; other graphical cellViews to image files (PNG, JPG, BMP, PPM, XBM, XPM).
;;
;; Usage in Virtuoso CIW:
;;   load("export_image.il")
;;   vdExportCurrentView(?outputFile "my_sch.png")
;;   vdExportCellView("standard_logic_components" "inverter" ?viewName "schematic" ?outputFile "inv.png")
;;   vdExportCellView("standard_logic_components" "nand2" ?viewName "symbol" ?preset "bicolor" ?outputFile "nand2_sym.png")
;;   vdExportCell("standard_logic_components" "nand2" ?outputDir "./images")
;;   vdExportLibrary("lab10_decoder_static" ?outputDir "./lab10/image" ?preset "white")
;;
;; Type vdExportUsage() in CIW anytime to see options and presets.
;; =============================================================================

procedure(vdExportUsage()
  printf("\n=== Virtuoso 6.1.8 Image Export Utility (export_image.il) ===\n")
  printf("Functions:\n")
  printf("  vdExportCurrentView(?outputFile nil ?width 1920 ?preset \"dark\" ...)\n")
  printf("  vdExportCellView(lib cell ?viewName \"schematic\" ?outputFile nil ?outputDir \".\" ...)\n")
  printf("  vdExportCell(lib cell ?views '(\"schematic\" \"symbol\") ?outputDir \"./images\" ...)\n")
  printf("  vdExportLibrary(lib ?views '(\"schematic\" \"symbol\") ?outputDir \"./images\" ?cellFilter nil ...)\n")
  printf("\nPresets (?preset):\n")
  printf("  \"dark\"        - Default Virtuoso dark background, fullColor\n")
  printf("  \"white\"       - White background, fullColor\n")
  printf("  \"bicolor\"     - White background, black foreground (great for reports/printing)\n")
  printf("  \"mono\"        - White background, grayscale/monochrome\n")
  printf("  \"transparent\" - Transparent background, fullColor (PNG recommended)\n")
  printf("\nCommon keyword options:\n")
  printf("  ?width 1920       ?height 0         ?scaleFactor nil\n")
  printf("  ?format \"png\"     ?hideGrid t       ?hideAxes t\n")
  printf("  ?exportRegion 'entireDesign  ('entireDesign | 'visibleArea | 'selectedArea)\n")
  printf("  ?haloType 'simple ?scaleHalos t     ?keepAspect t\n")
  printf("=============================================================\n")
  t
)

procedure(_vdEnsureParentDir(filePath)
  let((lastSlash dirLen dirPath)
    lastSlash = rindex(filePath "/")
    when(lastSlash
      dirLen = strlen(filePath) - strlen(lastSlash)
      when(dirLen > 0
        dirPath = substring(filePath 1 dirLen)
        unless(isDir(dirPath)
          system(sprintf(nil "mkdir -p %s" _vdShellQuote(dirPath)))
        )
      )
    )
    t
  )
)

procedure(_vdShellQuote(str)
  ;; Safely single-quote a string for sh/mkdir
  let((out ch i len)
    out = "'"
    len = strlen(str)
    for(i 1 len
      ch = substring(str i 1)
      if(ch == "'" then
        out = strcat(out "'\"'\"'")
      else
        out = strcat(out ch)
      )
    )
    strcat(out "'")
  )
)

procedure(_vdResolvePreset(preset bgColor fgColor colorType transparentBG)
  let((resBg resFg resColor resTrans p)
    p = lowerCase(if(stringp(preset) preset "dark"))
    cond(
      (p == "dark"
        resBg = ""
        resFg = ""
        resColor = 'fullColor
        resTrans = nil
      )
      (p == "white"
        resBg = "white"
        resFg = ""
        resColor = 'fullColor
        resTrans = nil
      )
      ((p == "bicolor" || p == "print")
        resBg = "white"
        resFg = "black"
        resColor = 'biColor
        resTrans = nil
      )
      ((p == "mono" || p == "monochrome" || p == "grayscale")
        resBg = "white"
        resFg = "black"
        resColor = 'monochrome
        resTrans = nil
      )
      (p == "transparent"
        resBg = ""
        resFg = ""
        resColor = 'fullColor
        resTrans = t
      )
      (t
        warn("vdExportImage: Unknown preset '%s', falling back to 'dark'.\n" preset)
        resBg = ""
        resFg = ""
        resColor = 'fullColor
        resTrans = nil
      )
    )
    ;; Explicit overrides take precedence over preset defaults
    when(bgColor resBg = bgColor)
    when(fgColor resFg = fgColor)
    when(colorType resColor = colorType)
    when(transparentBG != 'unset resTrans = transparentBG)
    list(resBg resFg resColor resTrans)
  )
)

procedure(vdExportImageWindow(@key
    (win nil)
    (outputFile nil)
    (format "png")
    (width 1920)
    (height 0)
    (scaleFactor nil)
    (preset "dark")
    (bgColor nil)
    (fgColor nil)
    (colorType nil)
    (transparentBG 'unset)
    (exportRegion 'entireDesign)
    (bBox nil)
    (haloType 'simple)
    (scaleHalos t)
    (hideGrid t)
    (hideAxes t)
    (keepAspect t)
    (verbose t)
  )
  let((targetWin cv libName cellName viewName resolved
       resBg resFg resColor resTrans winProps args ok)

    targetWin = if(win win hiGetCurrentWindow())
    unless(windowp(targetWin)
      error("vdExportImageWindow: No valid graphics window found.\n")
    )

    cv = geGetWindowCellView(targetWin)
    unless(outputFile
      if(cv then
        libName  = cv~>libName
        cellName = cv~>cellName
        viewName = cv~>viewName
        outputFile = sprintf(nil "%s_%s_%s.%s" libName cellName viewName format)
      else
        outputFile = sprintf(nil "virtuoso_export.%s" format)
      )
    )

    _vdEnsureParentDir(outputFile)

    resolved = _vdResolvePreset(preset bgColor fgColor colorType transparentBG)
    resBg    = nth(0 resolved)
    resFg    = nth(1 resolved)
    resColor = nth(2 resolved)
    resTrans = nth(3 resolved)

    winProps = nil
    when(hideAxes
      winProps = cons(list("drawAxesOn" nil) winProps)
    )
    when(hideGrid
      winProps = cons(list("drawGridOn" nil) winProps)
    )

    args = list(
      '?fileName outputFile
      '?window targetWin
      '?exportRegion exportRegion
      '?haloType haloType
      '?scaleHalos scaleHalos
      '?keepAspect keepAspect
      '?colorType resColor
      '?verbose verbose
    )

    ;; Note: In IC618 hiExportImage, ?scaleFactor overrides ?width/?height if both
    ;; are supplied. Only pass ?scaleFactor when explicitly provided.
    if(scaleFactor then
      args = append(args list('?scaleFactor float(scaleFactor)))
    else
      args = append(args list('?width width '?height height))
    )

    when(bBox
      args = append(args list('?bBox bBox))
    )

    if(resTrans then
      args = append(args list('?transparentBG t))
    else
      args = append(args list('?transparentBG nil))
      when(resBg != ""
        args = append(args list('?bgColor resBg))
      )
    )

    when(resFg != ""
      args = append(args list('?fgColor resFg))
    )

    when(winProps
      args = append(args list('?windowProps winProps))
    )

    ok = apply('hiExportImage args)
    if(ok then
      outputFile
    else
      warn("vdExportImageWindow: hiExportImage failed for '%s'.\n" outputFile)
      nil
    )
  )
)

procedure(vdExportCurrentView(@key
    (outputFile nil)
    (format "png")
    (width 1920)
    (height 0)
    (scaleFactor nil)
    (preset "dark")
    (bgColor nil)
    (fgColor nil)
    (colorType nil)
    (transparentBG 'unset)
    (exportRegion 'entireDesign)
    (bBox nil)
    (haloType 'simple)
    (scaleHalos t)
    (hideGrid t)
    (hideAxes t)
    (keepAspect t)
    (verbose t)
  )
  vdExportImageWindow(
    ?win hiGetCurrentWindow()
    ?outputFile outputFile
    ?format format
    ?width width
    ?height height
    ?scaleFactor scaleFactor
    ?preset preset
    ?bgColor bgColor
    ?fgColor fgColor
    ?colorType colorType
    ?transparentBG transparentBG
    ?exportRegion exportRegion
    ?bBox bBox
    ?haloType haloType
    ?scaleHalos scaleHalos
    ?hideGrid hideGrid
    ?hideAxes hideAxes
    ?keepAspect keepAspect
    ?verbose verbose
  )
)

procedure(vdExportCellView(libName cellName @key
    (viewName "schematic")
    (outputFile nil)
    (outputDir ".")
    (format "png")
    (includeLibInName nil)
    (width 1920)
    (height 0)
    (scaleFactor nil)
    (preset "dark")
    (bgColor nil)
    (fgColor nil)
    (colorType nil)
    (transparentBG 'unset)
    (exportRegion 'entireDesign)
    (haloType 'simple)
    (scaleHalos t)
    (hideGrid t)
    (hideAxes t)
    (keepAspect t)
    (closeWindow t)
    (verbose t)
  )
  prog((libObj viewObj existingWins win wasAlreadyOpen targetFile res)

    libObj = ddGetObj(libName)
    unless(libObj
      warn("vdExportCellView: Library '%s' not found in cds.lib.\n" libName)
      return(nil)
    )

    viewObj = ddGetObj(libName cellName viewName)
    unless(viewObj
      when(verbose
        printf("INFO: Skipping %s/%s/%s (view does not exist).\n" libName cellName viewName)
      )
      return(nil)
    )

    targetFile = outputFile
    unless(targetFile
      if(includeLibInName then
        targetFile = sprintf(nil "%s/%s_%s_%s.%s" outputDir libName cellName viewName format)
      else
        targetFile = sprintf(nil "%s/%s_%s.%s" outputDir cellName viewName format)
      )
    )

    existingWins = hiGetWindowList()
    win = geOpen(?lib libName ?cell cellName ?view viewName ?mode "r")
    unless(windowp(win)
      warn("vdExportCellView: Could not open window for %s/%s/%s.\n" libName cellName viewName)
      return(nil)
    )
    wasAlreadyOpen = member(win existingWins)

    res = vdExportImageWindow(
      ?win win
      ?outputFile targetFile
      ?format format
      ?width width
      ?height height
      ?scaleFactor scaleFactor
      ?preset preset
      ?bgColor bgColor
      ?fgColor fgColor
      ?colorType colorType
      ?transparentBG transparentBG
      ?exportRegion exportRegion
      ?haloType haloType
      ?scaleHalos scaleHalos
      ?hideGrid hideGrid
      ?hideAxes hideAxes
      ?keepAspect keepAspect
      ?verbose verbose
    )

    when(closeWindow && !wasAlreadyOpen
      hiCloseWindow(win)
    )

    return(res)
  )
)

procedure(vdExportCell(libName cellName @key
    (views '("schematic" "symbol"))
    (outputDir "./images")
    (format "png")
    (includeLibInName nil)
    (width 1920)
    (height 0)
    (scaleFactor nil)
    (preset "dark")
    (bgColor nil)
    (fgColor nil)
    (colorType nil)
    (transparentBG 'unset)
    (exportRegion 'entireDesign)
    (haloType 'simple)
    (scaleHalos t)
    (hideGrid t)
    (hideAxes t)
    (keepAspect t)
    (closeWindow t)
    (verbose t)
  )
  let((exported outPath)
    exported = nil
    foreach(v views
      outPath = vdExportCellView(
        libName cellName
        ?viewName v
        ?outputDir outputDir
        ?format format
        ?includeLibInName includeLibInName
        ?width width
        ?height height
        ?scaleFactor scaleFactor
        ?preset preset
        ?bgColor bgColor
        ?fgColor fgColor
        ?colorType colorType
        ?transparentBG transparentBG
        ?exportRegion exportRegion
        ?haloType haloType
        ?scaleHalos scaleHalos
        ?hideGrid hideGrid
        ?hideAxes hideAxes
        ?keepAspect keepAspect
        ?closeWindow closeWindow
        ?verbose verbose
      )
      when(outPath
        exported = append1(exported outPath)
      )
    )
    exported
  )
)

procedure(vdExportLibrary(libName @key
    (views '("schematic" "symbol"))
    (outputDir "./images")
    (cellFilter nil)
    (format "png")
    (includeLibInName nil)
    (width 1920)
    (height 0)
    (scaleFactor nil)
    (preset "dark")
    (bgColor nil)
    (fgColor nil)
    (colorType nil)
    (transparentBG 'unset)
    (exportRegion 'entireDesign)
    (haloType 'simple)
    (scaleHalos t)
    (hideGrid t)
    (hideAxes t)
    (keepAspect t)
    (closeWindow t)
    (verbose t)
  )
  let((libObj exported cellName res)
    libObj = ddGetObj(libName)
    unless(libObj
      error("vdExportLibrary: Library '%s' not found in cds.lib.\n" libName)
    )
    exported = nil
    foreach(cellObj libObj~>cells
      cellName = cellObj~>name
      when(!cellFilter || rexMatchp(cellFilter cellName)
        res = vdExportCell(
          libName cellName
          ?views views
          ?outputDir outputDir
          ?format format
          ?includeLibInName includeLibInName
          ?width width
          ?height height
          ?scaleFactor scaleFactor
          ?preset preset
          ?bgColor bgColor
          ?fgColor fgColor
          ?colorType colorType
          ?transparentBG transparentBG
          ?exportRegion exportRegion
          ?haloType haloType
          ?scaleHalos scaleHalos
          ?hideGrid hideGrid
          ?hideAxes hideAxes
          ?keepAspect keepAspect
          ?closeWindow closeWindow
          ?verbose verbose
        )
        exported = append(exported res)
      )
    )
    printf("\nExported %d image(s) from library '%s' to '%s'.\n" length(exported) libName outputDir)
    exported
  )
)

printf("Loaded export_image.il. Run vdExportUsage() for help.\n")

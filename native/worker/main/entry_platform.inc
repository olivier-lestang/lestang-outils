// Fragment of native/worker/main.cpp: platform-specific command-line entry dispatch.
//
// Textually included inside main(), before the self-test statements; not a standalone translation unit.
// Keep the original statement order when editing this fragment.
#if defined(__APPLE__)
  if (argc == 2 && std::string(argv[1]) == "--xpc-self-test") {
    return RunXPCSelfTest();
  }
  if (argc == 2 && std::string(argv[1]) == "--xpc-process-probe") {
    return RunXPCProcessProbe();
  }
  if (argc == 2 && std::string(argv[1]) == "--xpc-network-probe") {
    return RunXPCNetworkProbe();
  }
  if (argc == 2 && std::string(argv[1]) == "--xpc-network-external-probe") {
    return RunXPCExternalNetworkProbe();
  }
  if (argc >= 2 && std::string(argv[1]) == "--apply-limits") {
    return RunXPCApplyLimits(argc, argv);
  }
  if (argc >= 4 && std::string(argv[1]) == "--xpc-resource-probe") {
    return RunXPCResourceProbe(argc, argv);
  }
  if (argc >= 8 && std::string(argv[1]) == "--xpc-pdf-render") {
    return RunXPCPdfRender(argc, argv);
  }
#endif
#if !defined(__APPLE__)
  // Fail closed on the other platforms: the pinned pdfium of the macOS
  // documents service has no sibling here yet, so the render command line
  // refuses instead of falling back to any in-process implementation.
  if (argc >= 2 && std::string(argv[1]) == "--xpc-pdf-render") {
    std::fprintf(stderr,
                 "{\"event\":\"xpc_pdf_render\",\"ok\":false,"
                 "\"error\":\"pdfium_backend_unavailable\"}\n");
    return 2;
  }
#endif


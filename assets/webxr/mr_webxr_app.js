(function () {
  "use strict";

  const VIEWER_EYE_POS = { x: 0, y: 1.6, z: 0 }; // chỉnh độ cao mắt giả lập (mét)
  const poseController = window.MrPoseController;
  const renderer = window.MrSpatialRenderer.createRenderer(
    document.getElementById("mr-canvas")
  );

  const ui = {
    canvas: document.getElementById("mr-canvas"),
    btnEnterXr: document.getElementById("btn-enter-xr"),
    btnModeLerp: document.getElementById("btn-mode-lerp"),
    btnModeWorld: document.getElementById("btn-mode-world"),
    btnRecenter: document.getElementById("btn-recenter"),
    btnAutoPan: document.getElementById("btn-auto-pan"),
    sliderYaw: document.getElementById("slider-yaw"),
    sliderPitch: document.getElementById("slider-pitch"),
    yawValue: document.getElementById("yaw-value"),
    pitchValue: document.getElementById("pitch-value"),
    selectLerp: document.getElementById("select-lerp"),
    wsStatus: document.getElementById("ws-status"),
    rttValue: document.getElementById("rtt-value"),
    fpsValue: document.getElementById("fps-value"),
    packetCount: document.getElementById("packet-count"),
    webxrSupport: document.getElementById("webxr-support"),
    activeMode: document.getElementById("active-mode"),
    sourceText: document.getElementById("source-text"),
    translatedText: document.getElementById("translated-text"),
    btnReconnect: document.getElementById("btn-reconnect"),
    btnPing: document.getElementById("btn-ping")
  };

  const appState = {
    socket: null,
    receivedPackets: 0,
    yawDeg: 0,
    pitchDeg: 0,
    autoPan: false,
    autoPanPhase: 0,
    dragging: false,
    lastPointerX: 0,
    lastPointerY: 0,
    previewRafId: 0,
    xrSession: null,
    xrRefSpace: null,
    fpsFrames: 0,
    fpsLastTime: performance.now()
  };

  // Cập nhật nhãn và màu trạng thái kết nối Secure WebSocket.
  function updateWsStatus(text, cssClass) {
    ui.wsStatus.textContent = text;
    ui.wsStatus.className = "metric-value " + cssClass;
  }

  // Gửi một đối tượng JSON qua kênh WebSocket đang mở.
  function sendJson(payload) {
    if (!appState.socket || appState.socket.readyState !== WebSocket.OPEN) {
      return false;
    }
    appState.socket.send(JSON.stringify(payload));
    return true;
  }

  // Phản hồi gói pong giữ nguyên dấu thời gian gốc để đo độ trễ RTT.
  function sendPongReply(pingId, sentAt) {
    sendJson({
      type: "pong",
      pingId: String(pingId),
      sentAt: sentAt
    });
  }

  // Đồng bộ giao diện các nút chế độ và hệ số LERP theo trạng thái hiện tại.
  function syncModeUi() {
    const current = poseController.getState();
    const isWorld = current.mode === "world_locked";
    renderer.setMode(current.mode);
    ui.activeMode.textContent = isWorld
      ? "Ghim không gian"
      : "Bám mượt LERP";
    ui.btnModeLerp.classList.toggle("active", !isWorld);
    ui.btnModeWorld.classList.toggle("active", isWorld);
    ui.selectLerp.value = String(current.lerpFactor);
  }

  // Xử lý gói tin phụ đề song ngữ mới nhận từ điện thoại.
  function handleSubtitleMessage(msg) {
    appState.receivedPackets += 1;
    ui.packetCount.textContent = String(appState.receivedPackets);
    const src = msg.sourceText || "";
    const tr = msg.translatedText || "";
    ui.sourceText.textContent = src;
    ui.translatedText.textContent = tr;
    renderer.setSubtitle(src, tr);
    if (typeof msg.sentAt === "number") {
      sendPongReply("sub_" + msg.seq, msg.sentAt);
    }
  }

  // Áp dụng gói cấu hình không gian 3D nhận từ điện thoại.
  function handleConfigMessage(msg) {
    poseController.setConfig({
      mode: msg.mode,
      lerpFactor: msg.lerpFactor,
      distance: msg.distance,
      verticalOffset: msg.verticalOffset,
      recenter: msg.recenter
    });
    if (typeof msg.fontScale === "number") {
      renderer.setFontScale(msg.fontScale);
    }
    syncModeUi();
  }

  // Tính độ trễ khứ hồi RTT khi nhận phản hồi pong.
  function handlePongMessage(msg) {
    if (typeof msg.sentAt !== "number") {
      return;
    }
    const rtt = Math.max(0, Date.now() - msg.sentAt);
    ui.rttValue.textContent = String(rtt) + " ms";
  }

  // Phân loại và điều hướng 4 loại gói tin JSON từ WebSocket.
  function handleIncomingMessage(rawData) {
    let msg = null;
    try {
      msg = JSON.parse(rawData);
    } catch (_) {
      return;
    }
    if (!msg || typeof msg.type !== "string") {
      return;
    }
    if (msg.type === "ping") {
      sendPongReply(msg.pingId || "0", msg.sentAt);
    } else if (msg.type === "pong") {
      handlePongMessage(msg);
    } else if (msg.type === "subtitle") {
      handleSubtitleMessage(msg);
    } else if (msg.type === "config") {
      handleConfigMessage(msg);
    }
  }

  // Đóng kết nối WebSocket cũ trước khi tạo phiên mới.
  function closeExistingSocket() {
    if (!appState.socket) {
      return;
    }
    appState.socket.onopen = null;
    appState.socket.onmessage = null;
    appState.socket.onclose = null;
    appState.socket.onerror = null;
    appState.socket.close();
    appState.socket = null;
  }

  // Kết nối tới trạm phát Secure WebSocket nội bộ trên điện thoại.
  function connectWebSocket() {
    closeExistingSocket();
    updateWsStatus("Đang kết nối", "status-connecting");
    const wsUrl = "wss://" + window.location.host + "/ws";
    const socket = new WebSocket(wsUrl);
    appState.socket = socket;
    socket.onopen = function () {
      updateWsStatus("Đã kết nối", "status-connected");
    };
    socket.onmessage = function (event) {
      handleIncomingMessage(event.data);
    };
    socket.onerror = function () {
      updateWsStatus("Lỗi kết nối", "status-disconnected");
    };
    socket.onclose = function () {
      updateWsStatus("Mất kết nối", "status-disconnected");
    };
  }

  // Gửi gói ping thủ công để kiểm tra độ trễ đường truyền.
  function sendManualPing() {
    const sent = sendJson({
      type: "ping",
      pingId: "web_" + Date.now(),
      sentAt: Date.now()
    });
    if (!sent) {
      updateWsStatus("Chưa có kết nối", "status-disconnected");
    }
  }

  // Cập nhật kích thước canvas 3D Preview theo độ phân giải hiển thị.
  function resizePreviewCanvas() {
    const dpr = Math.min(window.devicePixelRatio || 1, 2);
    const width = Math.max(300, Math.floor(ui.canvas.clientWidth * dpr));
    const height = Math.max(200, Math.floor(ui.canvas.clientHeight * dpr));
    if (ui.canvas.width !== width || ui.canvas.height !== height) {
      ui.canvas.width = width;
      ui.canvas.height = height;
    }
  }

  // Cập nhật giá trị góc xoay đầu và đồng bộ thanh trượt giao diện.
  function applyHeadAngles(yawDeg, pitchDeg) {
    appState.yawDeg = Math.max(-75, Math.min(75, yawDeg));
    appState.pitchDeg = Math.max(-35, Math.min(35, pitchDeg));
    ui.sliderYaw.value = String(Math.round(appState.yawDeg));
    ui.sliderPitch.value = String(Math.round(appState.pitchDeg));
    ui.yawValue.textContent = String(Math.round(appState.yawDeg)) + " độ";
    ui.pitchValue.textContent = String(Math.round(appState.pitchDeg)) + " độ";
  }

  // Đo và hiển thị tốc độ khung hình FPS mỗi 500ms.
  function updateFpsCounter(now) {
    appState.fpsFrames += 1;
    const elapsed = now - appState.fpsLastTime;
    if (elapsed >= 500) {
      const fps = Math.round((appState.fpsFrames * 1000) / elapsed);
      ui.fpsValue.textContent = String(fps) + " FPS";
      appState.fpsFrames = 0;
      appState.fpsLastTime = now;
    }
  }

  // Vòng lặp dựng khung hình 3D Preview trên trình duyệt máy tính.
  function previewTick(now) {
    if (appState.xrSession) {
      return;
    }
    resizePreviewCanvas();
    if (appState.autoPan) {
      appState.autoPanPhase += 0.02;
      applyHeadAngles(Math.sin(appState.autoPanPhase) * 42, appState.pitchDeg);
    }
    const forward = poseController.forwardFromYawPitch(
      appState.yawDeg,
      appState.pitchDeg
    );
    const panelPose = poseController.updatePose(VIEWER_EYE_POS, forward);
    renderer.renderPreviewFrame(VIEWER_EYE_POS, forward, panelPose);
    updateFpsCounter(now);
    appState.previewRafId = window.requestAnimationFrame(previewTick);
  }

  // Bắt đầu hoặc tiếp tục vòng lặp dựng 3D Preview.
  function startPreviewLoop() {
    if (appState.previewRafId) {
      window.cancelAnimationFrame(appState.previewRafId);
    }
    appState.previewRafId = window.requestAnimationFrame(previewTick);
  }

  // Bắt đầu kéo xoay góc nhìn bằng chuột hoặc chạm ngón tay.
  function beginPointerDrag(clientX, clientY) {
    appState.dragging = true;
    appState.autoPan = false;
    ui.btnAutoPan.classList.remove("active");
    appState.lastPointerX = clientX;
    appState.lastPointerY = clientY;
  }

  // Cập nhật góc xoay Yaw/Pitch khi kéo chuột hoặc vuốt ngón tay.
  function movePointerDrag(clientX, clientY) {
    if (!appState.dragging) {
      return;
    }
    const dx = clientX - appState.lastPointerX;
    const dy = clientY - appState.lastPointerY;
    appState.lastPointerX = clientX;
    appState.lastPointerY = clientY;
    applyHeadAngles(appState.yawDeg + dx * 0.25, appState.pitchDeg - dy * 0.2);
  }

  // Gắn sự kiện kéo chuột và chạm cảm ứng cho khung canvas 3D Preview.
  function bindCanvasDragEvents() {
    ui.canvas.addEventListener("mousedown", function (e) {
      beginPointerDrag(e.clientX, e.clientY);
    });
    window.addEventListener("mousemove", function (e) {
      movePointerDrag(e.clientX, e.clientY);
    });
    window.addEventListener("mouseup", function () {
      appState.dragging = false;
    });
    ui.canvas.addEventListener("touchstart", function (e) {
      if (e.touches.length > 0) {
        beginPointerDrag(e.touches[0].clientX, e.touches[0].clientY);
      }
    }, { passive: true });
    ui.canvas.addEventListener("touchmove", function (e) {
      if (e.touches.length > 0) {
        movePointerDrag(e.touches[0].clientX, e.touches[0].clientY);
      }
    }, { passive: true });
    ui.canvas.addEventListener("touchend", function () {
      appState.dragging = false;
    });
  }

  // Vòng lặp dựng khung hình WebXR trên kính Meta Quest 3.
  function onXrAnimationFrame(now, frame) {
    const session = frame.session;
    if (session !== appState.xrSession) {
      return;
    }
    renderer.renderXrFrame(
      session,
      frame,
      appState.xrRefSpace,
      poseController
    );
    updateFpsCounter(now);
    session.requestAnimationFrame(onXrAnimationFrame);
  }

  // Xin hệ tọa độ sàn phòng hoặc fallback sang hệ tọa độ cục bộ.
  function requestBestReferenceSpace(session) {
    return session.requestReferenceSpace("local-floor").catch(function () {
      return session.requestReferenceSpace("local");
    });
  }

  // Dọn dẹp khi thoát phiên WebXR và khôi phục vòng lặp 3D Preview.
  function handleXrSessionEnded() {
    appState.xrSession = null;
    appState.xrRefSpace = null;
    ui.btnEnterXr.disabled = false;
    ui.btnEnterXr.textContent = "Bật Thực Tế Hỗn Hợp WebXR Passthrough";
    startPreviewLoop();
  }

  // Khởi chạy phiên thực tế hỗn hợp WebXR immersive-ar trên Meta Quest 3.
  function enterXrSession() {
    if (!navigator.xr || appState.xrSession) {
      return;
    }
    ui.btnEnterXr.disabled = true;
    navigator.xr.isSessionSupported("immersive-ar").then(function (ok) {
      if (!ok) {
        ui.btnEnterXr.disabled = false;
        return null;
      }
      return renderer.gl.makeXRCompatible().then(function () {
        return navigator.xr.requestSession("immersive-ar", {
          optionalFeatures: ["local-floor"]
        });
      });
    }).then(function (session) {
      if (!session) {
        return;
      }
      setupStartedXrSession(session);
    }).catch(function () {
      ui.btnEnterXr.disabled = false;
    });
  }

  // Cấu hình lớp dựng WebGL và các sự kiện tương tác cho phiên WebXR đã mở.
  function setupStartedXrSession(session) {
    appState.xrSession = session;
    if (appState.previewRafId) {
      window.cancelAnimationFrame(appState.previewRafId);
      appState.previewRafId = 0;
    }
    const xrLayer = new XRWebGLLayer(session, renderer.gl, { alpha: true });
    session.updateRenderState({ baseLayer: xrLayer });
    session.addEventListener("select", function () {
      poseController.toggleMode();
      syncModeUi();
    });
    session.addEventListener("end", handleXrSessionEnded);
    requestBestReferenceSpace(session).then(function (refSpace) {
      appState.xrRefSpace = refSpace;
      poseController.requestRecenter();
      session.requestAnimationFrame(onXrAnimationFrame);
    });
  }

  // Kiểm tra khả năng hỗ trợ WebXR immersive-ar của trình duyệt hiện tại.
  function checkWebXrSupport() {
    if (!navigator.xr || typeof navigator.xr.isSessionSupported !== "function") {
      ui.webxrSupport.textContent = "Không hỗ trợ";
      ui.webxrSupport.className = "metric-value status-disconnected";
      ui.btnEnterXr.disabled = true;
      return;
    }
    navigator.xr.isSessionSupported("immersive-ar").then(function (supported) {
      ui.webxrSupport.textContent = supported ? "Có hỗ trợ" : "Chế độ PC 3D";
      ui.webxrSupport.className = supported
        ? "metric-value status-connected"
        : "metric-value status-connecting";
      ui.btnEnterXr.disabled = !supported;
    }).catch(function () {
      ui.webxrSupport.textContent = "Lỗi kiểm tra";
      ui.webxrSupport.className = "metric-value status-disconnected";
      ui.btnEnterXr.disabled = true;
    });
  }

  // Gắn sự kiện điều khiển các nút giao diện và thanh trượt góc nhìn.
  function bindControlEvents() {
    ui.btnEnterXr.addEventListener("click", enterXrSession);
    ui.btnReconnect.addEventListener("click", connectWebSocket);
    ui.btnPing.addEventListener("click", sendManualPing);
    ui.btnModeLerp.addEventListener("click", function () {
      poseController.setConfig({ mode: "smooth_lerp" });
      syncModeUi();
    });
    ui.btnModeWorld.addEventListener("click", function () {
      poseController.setConfig({ mode: "world_locked" });
      syncModeUi();
    });
    ui.btnRecenter.addEventListener("click", function () {
      poseController.requestRecenter();
    });
    ui.btnAutoPan.addEventListener("click", function () {
      appState.autoPan = !appState.autoPan;
      ui.btnAutoPan.classList.toggle("active", appState.autoPan);
    });
  }

  // Gắn sự kiện cho thanh trượt góc xoay đầu và bộ chọn hệ số LERP.
  function bindSliderEvents() {
    ui.sliderYaw.addEventListener("input", function () {
      appState.autoPan = false;
      ui.btnAutoPan.classList.remove("active");
      applyHeadAngles(Number(ui.sliderYaw.value), appState.pitchDeg);
    });
    ui.sliderPitch.addEventListener("input", function () {
      applyHeadAngles(appState.yawDeg, Number(ui.sliderPitch.value));
    });
    ui.selectLerp.addEventListener("change", function () {
      poseController.setConfig({ lerpFactor: Number(ui.selectLerp.value) });
      syncModeUi();
    });
  }

  // Khởi tạo toàn bộ giao diện WebXR Passthrough và vòng lặp 3D Preview.
  function initApp() {
    bindControlEvents();
    bindSliderEvents();
    bindCanvasDragEvents();
    applyHeadAngles(0, 0);
    syncModeUi();
    checkWebXrSupport();
    connectWebSocket();
    startPreviewLoop();
  }

  initApp();
})();


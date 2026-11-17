(function () {
  "use strict";

  const wsStatusEl = document.getElementById("ws-status");
  const rttValueEl = document.getElementById("rtt-value");
  const packetCountEl = document.getElementById("packet-count");
  const webxrSupportEl = document.getElementById("webxr-support");
  const sourceTextEl = document.getElementById("source-text");
  const translatedTextEl = document.getElementById("translated-text");
  const btnReconnect = document.getElementById("btn-reconnect");
  const btnPing = document.getElementById("btn-ping");

  let socket = null;
  let receivedPackets = 0;

  // Cập nhật nhãn và màu trạng thái kết nối WebSocket.
  function updateWsStatus(text, cssClass) {
    wsStatusEl.textContent = text;
    wsStatusEl.className = "metric-value " + cssClass;
  }

  // Gửi một đối tượng JSON lên máy chủ qua kênh WebSocket đang mở.
  function sendJson(payload) {
    if (!socket || socket.readyState !== WebSocket.OPEN) {
      return false;
    }
    socket.send(JSON.stringify(payload));
    return true;
  }

  // Phản hồi gói pong ngay khi nhận được ping hoặc phụ đề để đo độ trễ.
  function sendPongReply(pingId, sentAt) {
    sendJson({
      type: "pong",
      pingId: String(pingId),
      sentAt: sentAt
    });
  }

  // Xử lý gói phụ đề song ngữ và phản hồi pong giữ nguyên dấu thời gian gốc.
  function handleSubtitleMessage(msg) {
    receivedPackets += 1;
    packetCountEl.textContent = String(receivedPackets);
    sourceTextEl.textContent = msg.sourceText || "";
    translatedTextEl.textContent = msg.translatedText || "";
    if (typeof msg.sentAt === "number") {
      sendPongReply("sub_" + msg.seq, msg.sentAt);
    }
  }

  // Tính độ trễ khứ hồi RTT khi nhận phản hồi pong từ máy chủ.
  function handlePongMessage(msg) {
    if (typeof msg.sentAt !== "number") {
      return;
    }
    const rtt = Math.max(0, Date.now() - msg.sentAt);
    rttValueEl.textContent = String(rtt) + " ms";
  }

  // Phân loại và điều hướng từng gói tin JSON nhận được từ WebSocket.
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
    } else if (msg.type === "subtitle") {
      handleSubtitleMessage(msg);
    } else if (msg.type === "pong") {
      handlePongMessage(msg);
    }
  }

  // Đóng kết nối WebSocket cũ nếu còn tồn tại trước khi tạo phiên mới.
  function closeExistingSocket() {
    if (socket) {
      socket.onopen = null;
      socket.onmessage = null;
      socket.onclose = null;
      socket.onerror = null;
      socket.close();
      socket = null;
    }
  }

  // Khởi tạo kết nối Secure WebSocket tới trạm phát trên điện thoại.
  function connectWebSocket() {
    closeExistingSocket();
    updateWsStatus("Đang kết nối", "status-connecting");
    const wsUrl = "wss://" + window.location.host + "/ws";
    socket = new WebSocket(wsUrl);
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

  // Gửi gói ping thủ công từ trình duyệt để kiểm tra độ trễ đường truyền.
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

  // Kiểm tra trình duyệt có hỗ trợ phiên WebXR immersive-ar hay không.
  function checkWebXrSupport() {
    if (!navigator.xr || typeof navigator.xr.isSessionSupported !== "function") {
      webxrSupportEl.textContent = "Không hỗ trợ";
      webxrSupportEl.className = "metric-value status-disconnected";
      return;
    }
    navigator.xr.isSessionSupported("immersive-ar").then(function (supported) {
      webxrSupportEl.textContent = supported ? "Có hỗ trợ" : "Không hỗ trợ";
      webxrSupportEl.className = supported
        ? "metric-value status-connected"
        : "metric-value status-disconnected";
    }).catch(function () {
      webxrSupportEl.textContent = "Lỗi kiểm tra";
      webxrSupportEl.className = "metric-value status-disconnected";
    });
  }

  // Gắn sự kiện cho các nút bấm điều khiển và tự động kết nối khi mở trang.
  function initPage() {
    btnReconnect.addEventListener("click", connectWebSocket);
    btnPing.addEventListener("click", sendManualPing);
    checkWebXrSupport();
    connectWebSocket();
  }

  initPage();
})();


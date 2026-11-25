(function () {
  "use strict";

  const state = {
    mode: "smooth_lerp",
    lerpFactor: 0.08, // chỉnh hệ số LERP mặc định
    distanceMeters: 1.35, // chỉnh khoảng cách bảng phụ đề (mét)
    verticalOffset: -0.14, // chỉnh độ cao lệch theo trục dọc (mét)
    panelPos: { x: 0, y: 1.46, z: -1.35 }, // chỉnh vị trí khởi tạo bảng
    panelYaw: 0,
    initialized: false,
    pendingRecenter: false
  };

  // Giới hạn giá trị số trong đoạn [minVal, maxVal].
  function clampNumber(val, minVal, maxVal) {
    return Math.min(maxVal, Math.max(minVal, val));
  }

  // Đổi góc từ độ sang radian.
  function degToRad(deg) {
    return (deg * Math.PI) / 180;
  }

  // Chuẩn hóa vector 3D về độ dài đơn vị, trả hướng -Z nếu suy biến.
  function normalizeVec3(vec) {
    const len = Math.hypot(vec.x, vec.y, vec.z);
    if (len < 0.00001) {
      return { x: 0, y: 0, z: -1 };
    }
    return { x: vec.x / len, y: vec.y / len, z: vec.z / len };
  }

  // Tính vector hướng nhìn 3D từ góc xoay đầu Yaw và Pitch (đơn vị độ).
  function forwardFromYawPitch(yawDeg, pitchDeg) {
    const yawRad = degToRad(yawDeg);
    const pitchRad = degToRad(pitchDeg);
    const cosPitch = Math.cos(pitchRad);
    return normalizeVec3({
      x: Math.sin(yawRad) * cosPitch,
      y: Math.sin(pitchRad),
      z: -Math.cos(yawRad) * cosPitch
    });
  }

  // Tính vector hướng nhìn từ quaternion của XRViewerPose trên kính Quest 3.
  function forwardFromQuaternion(qx, qy, qz, qw) {
    return normalizeVec3({
      x: -2 * (qw * qy + qx * qz),
      y: 2 * (qw * qx - qy * qz),
      z: -(1 - 2 * (qx * qx + qy * qy))
    });
  }

  // Tính vị trí đích của bảng phụ đề phía trước mắt người đeo.
  function computeTargetPosition(viewerPos, forwardVec) {
    const dir = normalizeVec3(forwardVec);
    return {
      x: viewerPos.x + dir.x * state.distanceMeters,
      y: viewerPos.y + dir.y * state.distanceMeters + state.verticalOffset,
      z: viewerPos.z + dir.z * state.distanceMeters
    };
  }

  // Tính góc quay quanh trục Y để mặt bảng hướng thẳng về phía người đeo.
  function computeYawToViewer(viewerPos, panelPos) {
    return Math.atan2(viewerPos.x - panelPos.x, viewerPos.z - panelPos.z);
  }

  // Nội suy tuyến tính hai giá trị vô hướng theo hệ số t.
  function lerpScalar(current, target, t) {
    return current + (target - current) * t;
  }

  // Nội suy góc quay theo cung tròn ngắn nhất trong [-PI, PI].
  function lerpAngle(current, target, t) {
    let diff = target - current;
    while (diff > Math.PI) {
      diff -= Math.PI * 2;
    }
    while (diff < -Math.PI) {
      diff += Math.PI * 2;
    }
    return current + diff * t;
  }

  // Tạo bản sao trạng thái hiện tại của bộ điều khiển vị trí.
  function getState() {
    return {
      mode: state.mode,
      lerpFactor: state.lerpFactor,
      distanceMeters: state.distanceMeters,
      verticalOffset: state.verticalOffset,
      panelPos: {
        x: state.panelPos.x,
        y: state.panelPos.y,
        z: state.panelPos.z
      },
      panelYaw: state.panelYaw,
      initialized: state.initialized
    };
  }

  // Gán trực tiếp vị trí bảng phụ đề về ngay trước hướng nhìn hiện tại.
  function snapPanelToTarget(viewerPos, targetPos) {
    state.panelPos.x = targetPos.x;
    state.panelPos.y = targetPos.y;
    state.panelPos.z = targetPos.z;
    state.panelYaw = computeYawToViewer(viewerPos, state.panelPos);
    state.initialized = true;
    state.pendingRecenter = false;
  }

  // Cập nhật vị trí bảng phụ đề theo từng khung hình dựng cảnh 3D.
  function updatePose(viewerPos, forwardVec) {
    const targetPos = computeTargetPosition(viewerPos, forwardVec);
    if (!state.initialized || state.pendingRecenter) {
      snapPanelToTarget(viewerPos, targetPos);
    } else if (state.mode === "smooth_lerp") {
      const t = state.lerpFactor;
      state.panelPos.x = lerpScalar(state.panelPos.x, targetPos.x, t);
      state.panelPos.y = lerpScalar(state.panelPos.y, targetPos.y, t);
      state.panelPos.z = lerpScalar(state.panelPos.z, targetPos.z, t);
      const targetYaw = computeYawToViewer(viewerPos, state.panelPos);
      state.panelYaw = lerpAngle(state.panelYaw, targetYaw, t);
    }
    return {
      position: {
        x: state.panelPos.x,
        y: state.panelPos.y,
        z: state.panelPos.z
      },
      yaw: state.panelYaw,
      mode: state.mode
    };
  }

  // Áp dụng cấu hình không gian mới nhận từ điện thoại hoặc nút giao diện.
  function setConfig(cfg) {
    if (!cfg || typeof cfg !== "object") {
      return;
    }
    if (cfg.mode === "smooth_lerp" || cfg.mode === "world_locked") {
      state.mode = cfg.mode;
    }
    if (typeof cfg.lerpFactor === "number" && !Number.isNaN(cfg.lerpFactor)) {
      state.lerpFactor = clampNumber(cfg.lerpFactor, 0.01, 1.0);
    }
    if (typeof cfg.distance === "number" && !Number.isNaN(cfg.distance)) {
      state.distanceMeters = clampNumber(cfg.distance, 0.6, 4.0);
    }
    if (typeof cfg.verticalOffset === "number" && !Number.isNaN(cfg.verticalOffset)) {
      const oldOffset = state.verticalOffset;
      state.verticalOffset = clampNumber(cfg.verticalOffset, -0.5, 0.4); // chỉnh giới hạn độ lệch dọc (mét)
      if (state.mode === "world_locked" && state.initialized) {
        state.panelPos.y += state.verticalOffset - oldOffset;
      }
    }
    if (cfg.recenter === true) {
      state.pendingRecenter = true;
    }
  }

  // Chuyển đổi qua lại giữa chế độ bám mượt LERP và ghim không gian.
  function toggleMode() {
    state.mode =
      state.mode === "smooth_lerp" ? "world_locked" : "smooth_lerp";
    return state.mode;
  }

  // Yêu cầu đặt lại vị trí bảng phụ đề về ngay trước mắt ở khung hình kế tiếp.
  function requestRecenter() {
    state.pendingRecenter = true;
  }

  window.MrPoseController = {
    forwardFromYawPitch: forwardFromYawPitch,
    forwardFromQuaternion: forwardFromQuaternion,
    computeTargetPosition: computeTargetPosition,
    updatePose: updatePose,
    setConfig: setConfig,
    toggleMode: toggleMode,
    requestRecenter: requestRecenter,
    getState: getState
  };
})();


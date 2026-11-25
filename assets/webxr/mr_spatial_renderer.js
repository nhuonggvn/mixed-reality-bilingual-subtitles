(function () {
  "use strict";

  const PANEL_WIDTH_M = 0.94; // chỉnh chiều rộng bảng phụ đề 3D (mét)
  const PANEL_HEIGHT_M = 0.47; // chỉnh chiều cao bảng phụ đề 3D (mét)
  const TEX_WIDTH = 1024; // chỉnh chiều ngang ảnh texture bảng phụ đề
  const TEX_HEIGHT = 512; // chỉnh chiều dọc ảnh texture bảng phụ đề

  const GRID_VS = [
    "attribute vec3 aPos;",
    "attribute vec3 aColor;",
    "uniform mat4 uMvp;",
    "varying vec3 vColor;",
    "void main() {",
    "  vColor = aColor;",
    "  gl_Position = uMvp * vec4(aPos, 1.0);",
    "}"
  ].join("\n");

  const GRID_FS = [
    "precision mediump float;",
    "varying vec3 vColor;",
    "void main() {",
    "  gl_FragColor = vec4(vColor, 0.72);",
    "}"
  ].join("\n");

  const PANEL_VS = [
    "attribute vec3 aPos;",
    "attribute vec2 aUv;",
    "uniform mat4 uMvp;",
    "varying vec2 vUv;",
    "void main() {",
    "  vUv = aUv;",
    "  gl_Position = uMvp * vec4(aPos, 1.0);",
    "}"
  ].join("\n");

  const PANEL_FS = [
    "precision mediump float;",
    "varying vec2 vUv;",
    "uniform sampler2D uTex;",
    "void main() {",
    "  gl_FragColor = texture2D(uTex, vUv);",
    "}"
  ].join("\n");

  // Biên dịch một shader WebGL và kiểm tra lỗi biên dịch.
  function compileShader(gl, type, source) {
    const shader = gl.createShader(type);
    gl.shaderSource(shader, source);
    gl.compileShader(shader);
    if (!gl.getShaderParameter(shader, gl.COMPILE_STATUS)) {
      const msg = gl.getShaderInfoLog(shader) || "Lỗi biên dịch shader";
      gl.deleteShader(shader);
      throw new Error(msg);
    }
    return shader;
  }

  // Liên kết vertex shader và fragment shader thành chương trình WebGL.
  function createProgram(gl, vsSource, fsSource) {
    const vs = compileShader(gl, gl.VERTEX_SHADER, vsSource);
    const fs = compileShader(gl, gl.FRAGMENT_SHADER, fsSource);
    const program = gl.createProgram();
    gl.attachShader(program, vs);
    gl.attachShader(program, fs);
    gl.linkProgram(program);
    gl.deleteShader(vs);
    gl.deleteShader(fs);
    if (!gl.getProgramParameter(program, gl.LINK_STATUS)) {
      throw new Error(gl.getProgramInfoLog(program) || "Lỗi liên kết shader");
    }
    return program;
  }

  // Nhân hai ma trận 4x4 theo thứ tự cột trước (column-major).
  function multiplyMatrices(a, b) {
    const out = new Float32Array(16);
    for (let col = 0; col < 4; col += 1) {
      const b0 = b[col * 4];
      const b1 = b[col * 4 + 1];
      const b2 = b[col * 4 + 2];
      const b3 = b[col * 4 + 3];
      out[col * 4] = a[0] * b0 + a[4] * b1 + a[8] * b2 + a[12] * b3;
      out[col * 4 + 1] = a[1] * b0 + a[5] * b1 + a[9] * b2 + a[13] * b3;
      out[col * 4 + 2] = a[2] * b0 + a[6] * b1 + a[10] * b2 + a[14] * b3;
      out[col * 4 + 3] = a[3] * b0 + a[7] * b1 + a[11] * b2 + a[15] * b3;
    }
    return out;
  }

  // Tạo ma trận chiếu phối cảnh cho chế độ 3D Preview trên trình duyệt PC.
  function createPerspectiveMatrix(fovRad, aspect, near, far) {
    const f = 1.0 / Math.tan(fovRad * 0.5);
    const nf = 1.0 / (near - far);
    const out = new Float32Array(16);
    out[0] = f / Math.max(aspect, 0.1);
    out[5] = f;
    out[10] = (far + near) * nf;
    out[11] = -1;
    out[14] = 2 * far * near * nf;
    return out;
  }

  // Tạo ma trận góc nhìn camera từ vị trí mắt và điểm nhìn đích.
  function createLookAtMatrix(eye, target, up) {
    const zx = eye.x - target.x;
    const zy = eye.y - target.y;
    const zz = eye.z - target.z;
    const zLen = Math.hypot(zx, zy, zz) || 1;
    const z0 = zx / zLen;
    const z1 = zy / zLen;
    const z2 = zz / zLen;
    const xx = up.y * z2 - up.z * z1;
    const xy = up.z * z0 - up.x * z2;
    const xz = up.x * z1 - up.y * z0;
    const xLen = Math.hypot(xx, xy, xz) || 1;
    const x0 = xx / xLen;
    const x1 = xy / xLen;
    const x2 = xz / xLen;
    const y0 = z1 * x2 - z2 * x1;
    const y1 = z2 * x0 - z0 * x2;
    const y2 = z0 * x1 - z1 * x0;
    return new Float32Array([
      x0, y0, z0, 0,
      x1, y1, z1, 0,
      x2, y2, z2, 0,
      -(x0 * eye.x + x1 * eye.y + x2 * eye.z),
      -(y0 * eye.x + y1 * eye.y + y2 * eye.z),
      -(z0 * eye.x + z1 * eye.y + z2 * eye.z),
      1
    ]);
  }

  // Tạo ma trận biến đổi mô hình cho bảng phụ đề hướng về người đeo.
  function createBillboardModelMatrix(position, yawRad, scale) {
    const safeScale = Math.max(0.5, Math.min(2.0, scale || 1.0)); // chỉnh giới hạn tỷ lệ bảng 3D
    const c = Math.cos(yawRad) * safeScale;
    const s = Math.sin(yawRad) * safeScale;
    return new Float32Array([
      c, 0, -s, 0,
      0, safeScale, 0, 0,
      s, 0, c, 0,
      position.x, position.y, position.z, 1
    ]);
  }

  // Đẩy một đoạn thẳng kèm màu RGB vào mảng đỉnh lưới sàn.
  function pushGridSegment(verts, x1, z1, x2, z2, color) {
    verts.push(x1, 0, z1, color[0], color[1], color[2]);
    verts.push(x2, 0, z2, color[0], color[1], color[2]);
  }

  // Tạo bộ đệm đỉnh cho lưới mặt sàn [-4m..4m] và trục tham chiếu 3D Preview.
  function createGridBuffers(gl) {
    const verts = [];
    for (let i = -4; i <= 4; i += 1) {
      const color = i === 0 ? [0.22, 0.74, 0.97] : [0.2, 0.27, 0.38];
      pushGridSegment(verts, i, -4, i, 4, color);
      pushGridSegment(verts, -4, i, 4, i, color);
    }
    const vbo = gl.createBuffer();
    gl.bindBuffer(gl.ARRAY_BUFFER, vbo);
    gl.bufferData(gl.ARRAY_BUFFER, new Float32Array(verts), gl.STATIC_DRAW);
    return { buffer: vbo, vertexCount: verts.length / 6 };
  }

  // Tạo bộ đệm đỉnh cho mặt phẳng bảng phụ đề 3D kích thước 0.94m x 0.47m.
  function createPanelBuffers(gl) {
    const hw = PANEL_WIDTH_M * 0.5;
    const hh = PANEL_HEIGHT_M * 0.5;
    const quad = new Float32Array([
      -hw, -hh, 0, 0, 0,
      hw, -hh, 0, 1, 0,
      hw, hh, 0, 1, 1,
      -hw, -hh, 0, 0, 0,
      hw, hh, 0, 1, 1,
      -hw, hh, 0, 0, 1
    ]);
    const vbo = gl.createBuffer();
    gl.bindBuffer(gl.ARRAY_BUFFER, vbo);
    gl.bufferData(gl.ARRAY_BUFFER, quad, gl.STATIC_DRAW);
    return { buffer: vbo, vertexCount: 6 };
  }

  // Ngắt chuỗi văn bản thành các dòng vừa chiều rộng và giới hạn số dòng tối đa.
  function wrapText(ctx, text, maxWidth, maxLines) {
    const words = String(text || "").trim().split(/\s+/);
    const lines = [];
    let current = "";
    for (let i = 0; i < words.length; i += 1) {
      const candidate = current ? current + " " + words[i] : words[i];
      if (ctx.measureText(candidate).width <= maxWidth) {
        current = candidate;
      } else {
        if (current) {
          lines.push(current);
        }
        current = words[i];
        if (lines.length >= maxLines) {
          return lines;
        }
      }
    }
    if (current && lines.length < maxLines) {
      lines.push(current);
    }
    return lines;
  }

  // Vẽ hình chữ nhật bo góc dùng làm nền bảng phụ đề 2D.
  function drawRoundedRect(ctx, x, y, width, height, radius) {
    ctx.beginPath();
    ctx.moveTo(x + radius, y);
    ctx.lineTo(x + width - radius, y);
    ctx.quadraticCurveTo(x + width, y, x + width, y + radius);
    ctx.lineTo(x + width, y + height - radius);
    ctx.quadraticCurveTo(x + width, y + height, x + width - radius, y + height);
    ctx.lineTo(x + radius, y + height);
    ctx.quadraticCurveTo(x, y + height, x, y + height - radius);
    ctx.lineTo(x, y + radius);
    ctx.quadraticCurveTo(x, y, x + radius, y);
    ctx.closePath();
  }

  // Vẽ nhiều dòng văn bản bắt đầu từ tọa độ dọc yStart.
  function drawTextLines(ctx, lines, x, yStart, lineHeight) {
    for (let i = 0; i < lines.length; i += 1) {
      ctx.fillText(lines[i], x, yStart + i * lineHeight);
    }
  }

  // Vẽ toàn bộ nội dung phụ đề song ngữ và nhãn chế độ lên Canvas 2D ẩn.
  function paintSubtitleCanvas(ctx, state) {
    const textScale = Math.max(0.85, Math.min(1.18, state.fontScale || 1.0)); // chỉnh hệ số co giãn chữ trên Canvas 2D
    const srcSize = Math.round(36 * textScale); // chỉnh cỡ chữ câu gốc
    const srcLineH = Math.round(48 * textScale); // chỉnh khoảng cách dòng câu gốc
    const trSize = Math.round(44 * textScale); // chỉnh cỡ chữ bản dịch
    const trLineH = Math.round(58 * textScale); // chỉnh khoảng cách dòng bản dịch
    ctx.clearRect(0, 0, TEX_WIDTH, TEX_HEIGHT);
    drawRoundedRect(ctx, 14, 14, TEX_WIDTH - 28, TEX_HEIGHT - 28, 34);
    ctx.fillStyle = "rgba(15, 23, 42, 0.86)"; // chỉnh độ mờ nền bảng
    ctx.fill();
    ctx.lineWidth = 4;
    ctx.strokeStyle = "#38BDF8";
    ctx.stroke();
    ctx.fillStyle = "#38BDF8";
    ctx.font = "600 26px system-ui, sans-serif";
    const modeLabel =
      state.mode === "world_locked"
        ? "GHIM KHÔNG GIAN WORLD-LOCKED"
        : "BÁM MƯỢT LERP";
    ctx.fillText(modeLabel, 54, 74);
    ctx.fillStyle = "#E2E8F0";
    ctx.font = "500 " + srcSize + "px system-ui, sans-serif";
    const srcLines = wrapText(ctx, state.sourceText, TEX_WIDTH - 108, 2);
    drawTextLines(ctx, srcLines, 54, 152, srcLineH);
    ctx.fillStyle = "#34D399";
    ctx.font = "700 " + trSize + "px system-ui, sans-serif";
    const trLines = wrapText(ctx, state.translatedText, TEX_WIDTH - 108, 2);
    drawTextLines(ctx, trLines, 54, 316, trLineH);
  }

  // Tạo Canvas 2D ẩn phục vụ vẽ nội dung chữ song ngữ sắc nét.
  function createOffscreenContext() {
    const offscreen = document.createElement("canvas");
    offscreen.width = TEX_WIDTH;
    offscreen.height = TEX_HEIGHT;
    return {
      canvas: offscreen,
      ctx2d: offscreen.getContext("2d")
    };
  }

  // Đẩy ảnh từ Canvas 2D ẩn lên GPU khi nội dung hoặc chế độ thay đổi.
  function syncTextureIfDirty(r) {
    if (!r.state.isDirty) {
      return;
    }
    paintSubtitleCanvas(r.ctx2d, r.state);
    const gl = r.gl;
    gl.bindTexture(gl.TEXTURE_2D, r.tex);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
    gl.texImage2D(
      gl.TEXTURE_2D,
      0,
      gl.RGBA,
      gl.RGBA,
      gl.UNSIGNED_BYTE,
      r.offscreen
    );
    r.state.isDirty = false;
  }

  // Vẽ lưới mặt sàn tham chiếu dành riêng cho chế độ PC 3D Preview.
  function drawGrid(r, mvpMatrix) {
    const gl = r.gl;
    gl.useProgram(r.gridProg);
    gl.bindBuffer(gl.ARRAY_BUFFER, r.gridGeo.buffer);
    const posLoc = gl.getAttribLocation(r.gridProg, "aPos");
    const colLoc = gl.getAttribLocation(r.gridProg, "aColor");
    gl.enableVertexAttribArray(posLoc);
    gl.vertexAttribPointer(posLoc, 3, gl.FLOAT, false, 24, 0);
    gl.enableVertexAttribArray(colLoc);
    gl.vertexAttribPointer(colLoc, 3, gl.FLOAT, false, 24, 12);
    gl.uniformMatrix4fv(
      gl.getUniformLocation(r.gridProg, "uMvp"),
      false,
      mvpMatrix
    );
    gl.drawArrays(gl.LINES, 0, r.gridGeo.vertexCount);
  }

  // Vẽ bảng phụ đề song ngữ 3D theo ma trận chiếu và ma trận góc nhìn.
  function drawPanel(r, projMatrix, viewMatrix, panelPose) {
    const gl = r.gl;
    const model = createBillboardModelMatrix(
      panelPose.position,
      panelPose.yaw,
      r.state.fontScale
    );
    const mvp = multiplyMatrices(
      projMatrix,
      multiplyMatrices(viewMatrix, model)
    );
    gl.useProgram(r.panelProg);
    gl.bindBuffer(gl.ARRAY_BUFFER, r.panelGeo.buffer);
    const posLoc = gl.getAttribLocation(r.panelProg, "aPos");
    const uvLoc = gl.getAttribLocation(r.panelProg, "aUv");
    gl.enableVertexAttribArray(posLoc);
    gl.vertexAttribPointer(posLoc, 3, gl.FLOAT, false, 20, 0);
    gl.enableVertexAttribArray(uvLoc);
    gl.vertexAttribPointer(uvLoc, 2, gl.FLOAT, false, 20, 12);
    gl.activeTexture(gl.TEXTURE0);
    gl.bindTexture(gl.TEXTURE_2D, r.tex);
    gl.uniform1i(gl.getUniformLocation(r.panelProg, "uTex"), 0);
    gl.uniformMatrix4fv(gl.getUniformLocation(r.panelProg, "uMvp"), false, mvp);
    gl.drawArrays(gl.TRIANGLES, 0, r.panelGeo.vertexCount);
  }

  // Dựng một khung hình 3D Preview trên trình duyệt máy tính.
  function renderPreviewFrameWithState(r, viewerPos, forwardVec, panelPose) {
    syncTextureIfDirty(r);
    const gl = r.gl;
    gl.bindFramebuffer(gl.FRAMEBUFFER, null);
    gl.viewport(0, 0, gl.canvas.width, gl.canvas.height);
    gl.clearColor(0.043, 0.071, 0.125, 1.0);
    gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT);
    gl.enable(gl.DEPTH_TEST);
    const aspect = gl.canvas.width / Math.max(gl.canvas.height, 1);
    const proj = createPerspectiveMatrix((60 * Math.PI) / 180, aspect, 0.05, 50);
    const target = {
      x: viewerPos.x + forwardVec.x,
      y: viewerPos.y + forwardVec.y,
      z: viewerPos.z + forwardVec.z
    };
    const view = createLookAtMatrix(viewerPos, target, { x: 0, y: 1, z: 0 });
    drawGrid(r, multiplyMatrices(proj, view));
    drawPanel(r, proj, view, panelPose);
  }

  // Dựng một khung hình WebXR Passthrough trực tiếp lên kính Meta Quest 3.
  function renderXrFrameWithState(r, session, frame, refSpace, poseController) {
    syncTextureIfDirty(r);
    const pose = frame.getViewerPose(refSpace);
    if (!pose) {
      return;
    }
    const gl = r.gl;
    const layer = session.renderState.baseLayer;
    gl.bindFramebuffer(gl.FRAMEBUFFER, layer.framebuffer);
    gl.clearColor(0, 0, 0, 0);
    gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT);
    gl.enable(gl.DEPTH_TEST);
    const pos = pose.transform.position;
    const ori = pose.transform.orientation;
    const forward = poseController.forwardFromQuaternion(
      ori.x, ori.y, ori.z, ori.w
    );
    const panelPose = poseController.updatePose(
      { x: pos.x, y: pos.y, z: pos.z },
      forward
    );
    for (let i = 0; i < pose.views.length; i += 1) {
      const view = pose.views[i];
      const vp = layer.getViewport(view);
      gl.viewport(vp.x, vp.y, vp.width, vp.height);
      drawPanel(r, view.projectionMatrix, view.transform.inverse.matrix, panelPose);
    }
  }

  // Lấy ngữ cảnh WebGL tương thích WebXR và thiết lập trộn kênh Alpha.
  function initWebGlContext(canvas) {
    const gl = canvas.getContext("webgl", {
      alpha: true,
      antialias: true,
      premultipliedAlpha: true,
      xrCompatible: true
    });
    if (!gl) {
      throw new Error("Trình duyệt không hỗ trợ WebGL");
    }
    gl.enable(gl.BLEND);
    gl.blendFunc(gl.SRC_ALPHA, gl.ONE_MINUS_SRC_ALPHA);
    gl.pixelStorei(gl.UNPACK_FLIP_Y_WEBGL, true);
    return gl;
  }

  // Khởi tạo ngữ cảnh WebGL tương thích WebXR và nạp đầy đủ tài nguyên GPU.
  function createRendererContext(canvas) {
    const gl = initWebGlContext(canvas);
    const offscreen = createOffscreenContext();
    return {
      gl: gl,
      gridProg: createProgram(gl, GRID_VS, GRID_FS),
      panelProg: createProgram(gl, PANEL_VS, PANEL_FS),
      gridGeo: createGridBuffers(gl),
      panelGeo: createPanelBuffers(gl),
      tex: gl.createTexture(),
      offscreen: offscreen.canvas,
      ctx2d: offscreen.ctx2d,
      state: {
        mode: "smooth_lerp",
        fontScale: 1.0, // chỉnh tỷ lệ cỡ chữ bảng 3D mặc định
        sourceText: "Waiting for live bilingual speech",
        translatedText: "Đang chờ phụ đề song ngữ từ điện thoại",
        isDirty: true
      }
    };
  }

  // Cập nhật tỷ lệ cỡ chữ của bảng phụ đề trong giới hạn an toàn.
  function applyFontScale(r, scale) {
    if (typeof scale !== "number" || Number.isNaN(scale)) {
      return;
    }
    const clamped = Math.max(0.75, Math.min(1.5, scale)); // chỉnh giới hạn tỷ lệ chữ 3D
    if (r.state.fontScale !== clamped) {
      r.state.fontScale = clamped;
      r.state.isDirty = true;
    }
  }

  // Tạo bộ dựng cảnh WebGL nội bộ gắn với phần tử canvas mục tiêu.
  function createRenderer(canvas) {
    const r = createRendererContext(canvas);
    return {
      gl: r.gl,
      setSubtitle: function (sourceText, translatedText) {
        r.state.sourceText = sourceText || "";
        r.state.translatedText = translatedText || "";
        r.state.isDirty = true;
      },
      setMode: function (mode) {
        if (r.state.mode !== mode) {
          r.state.mode = mode;
          r.state.isDirty = true;
        }
      },
      setFontScale: function (scale) {
        applyFontScale(r, scale);
      },
      renderPreviewFrame: function (viewerPos, forwardVec, panelPose) {
        renderPreviewFrameWithState(r, viewerPos, forwardVec, panelPose);
      },
      renderXrFrame: function (session, frame, refSpace, poseController) {
        renderXrFrameWithState(r, session, frame, refSpace, poseController);
      }
    };
  }

  window.MrSpatialRenderer = {
    createRenderer: createRenderer
  };
})();


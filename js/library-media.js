/* Secure source-question image attachments for the shared library.
   Requires library_item_media_attachments.sql and the private Storage bucket. */
(function () {
  "use strict";
  var DX = window.DX;
  if (!DX) return;
  var bucket = "library-question-media", busy = {}, learnerPending = {};
  function cloud() { return DX.cloud; }
  function esc(v) { return DX.esc(String(v == null ? "" : v)); }
  function toast(msg, bad) {
    if (typeof DX.toast === "function") {
      try { DX.toast(msg, bad ? "error" : "success"); return; } catch (e) { console.warn("DxDrill toast failed:", e); }
    }
    var region = document.getElementById("toast-region");
    if (!region) {
      region = document.createElement("div");
      region.id = "toast-region";
      region.className = "dxtoast-region";
      region.setAttribute("aria-live", "polite");
      region.setAttribute("aria-atomic", "true");
      document.body.appendChild(region);
    }
    var note = document.createElement("p");
    note.className = "note " + (bad ? "bad" : "good");
    note.setAttribute("role", bad ? "alert" : "status");
    note.textContent = msg;
    region.appendChild(note);
    window.setTimeout(function () { if (note.parentNode) note.parentNode.removeChild(note); }, 8000);
  }
  function errorText(err) {
    if (!err) return "Unknown error";
    return [err.message, err.details, err.hint, err.code ? "Code: " + err.code : ""].filter(Boolean).join(" · ") || String(err);
  }
  function extension(file) {
    var m = { "image/jpeg":"jpg", "image/png":"png", "image/webp":"webp", "image/gif":"gif" };
    return m[file.type] || "";
  }
  function signed(sb, path) {
    return sb.storage.from(bucket).createSignedUrl(path, 3600).then(function (r) {
      if (r.error) throw r.error;
      return r.data.signedUrl;
    });
  }
  function renderLearnerMedia() {
    var c = cloud(), root = document.querySelector("#app");
    if (!c || !c.user || !c.sb || !root || location.hash !== "#library") return;
    var cards = Array.prototype.slice.call(root.querySelectorAll(".catalogue-item[data-library-item-id]")).filter(function (el) { return el.getAttribute("data-library-media-rendered") !== "1"; });
    if (!cards.length) return;
    var ids = cards.map(function (el) { return el.getAttribute("data-library-item-id"); }).filter(function (id) { if (learnerPending[id]) return false; learnerPending[id] = true; return true; });
    if (!ids.length) return;
    c.sb.from("library_item_media").select("id,item_id,storage_path,alt_text,caption,sort_order")
      .in("item_id", ids).eq("status", "published").order("sort_order", { ascending: true })
      .then(function (r) {
        if (r.error) throw r.error;
        var rows = r.data || [];
        return Promise.all(rows.map(function (m) {
          return signed(c.sb, m.storage_path).then(function (url) { m.signed_url = url; return m; });
        }));
      }).then(function (rows) {
        cards.forEach(function (card) {
          var id = card.getAttribute("data-library-item-id");
          var media = rows.filter(function (m) { return m.item_id === id; });
          var old = card.querySelector(".catalogue-source-media");
          if (old) old.remove();
          card.setAttribute("data-library-media-rendered", "1");
          if (!media.length) return;
          var section = document.createElement("div");
          section.className = "catalogue-source-media";
          section.setAttribute("aria-label", "Question image attachments");
          media.forEach(function (m) {
            var figure = document.createElement("figure");
            figure.className = "catalogue-source-media-figure";
            var img = document.createElement("img");
            img.src = m.signed_url; img.alt = m.alt_text; img.loading = "lazy";
            img.style.cssText = "display:block;max-width:100%;height:auto;border-radius:10px";
            figure.appendChild(img);
            if (m.caption) {
              var cap = document.createElement("figcaption"); cap.textContent = m.caption;
              figure.appendChild(cap);
            }
            section.appendChild(figure);
          });
          var prompt = card.querySelector(".catalogue-source-prompt");
          if (prompt) prompt.insertAdjacentElement("afterend", section);
        });
      }).catch(function (e) { console.warn("Question media could not be loaded:", e && e.message); }).finally(function () { ids.forEach(function (id) { learnerPending[id] = false; }); });
  }
  function mediaPanel(itemId, host) {
    var c = cloud();
    if (!c || !c.sb || !c.user) return;
    var panel = host.querySelector(".library-media-panel");
    if (!panel) {
      panel = document.createElement("section");
      panel.className = "library-media-panel library-workflow-block";
      panel.innerHTML = '<h5>Question images</h5><div class="library-media-list">' + DX.loadingHtml("Loading question images", "Retrieving attached source images…", 2) + '</div>' +
        '<div class="library-item-form"><div class="field"><label class="label" for="library-media-file-' + esc(itemId) + '">Image file (JPEG, PNG, WebP or GIF; max 5 MB)</label>' +
        '<input type="file" id="library-media-file-' + esc(itemId) + '" accept="image/jpeg,image/png,image/webp,image/gif"></div>' +
        '<div class="field"><label class="label" for="library-media-alt-' + esc(itemId) + '">Accessible description</label>' +
        '<input id="library-media-alt-' + esc(itemId) + '" maxlength="500" placeholder="Describe what the image shows"></div>' +
        '<div class="field"><label class="label" for="library-media-caption-' + esc(itemId) + '">Caption (optional)</label>' +
        '<input id="library-media-caption-' + esc(itemId) + '" maxlength="500" placeholder="e.g. ECG tracing supplied with the original question"></div>' +
        '<button type="button" class="btn small" data-library-media-upload="' + esc(itemId) + '">Upload image as draft</button></div>';
      host.appendChild(panel);
    }
    var list = panel.querySelector(".library-media-list");
    if (panel.getAttribute("data-loading") === "1") return;
    panel.setAttribute("data-loading", "1");
    c.sb.from("library_item_media").select("id,item_id,storage_path,file_name,alt_text,caption,status,sort_order")
      .eq("item_id", itemId).order("sort_order", { ascending: true })
      .then(function (r) {
        if (r.error) throw r.error;
        if (!list || !list.isConnected) return;
        var rows = r.data || [];
        list.innerHTML = rows.length ? rows.map(function (m) {
          return '<div class="rep-item"><span class="label">' + esc(m.status) + '</span><p>' + esc(m.file_name) + ' · ' + esc(m.alt_text) +
            (m.caption ? ' · ' + esc(m.caption) : '') + '</p>' +
            '<button type="button" class="btn small" data-library-media-preview="' + esc(m.id) + '">Preview</button>' +
            (m.status === "draft" ? '<button type="button" class="btn small primary" data-library-media-publish="' + esc(m.id) + '" data-item="' + esc(itemId) + '">Publish image with source question</button>' : '') +
            '</div>';
        }).join("") : '<p class="muted">No images attached yet.</p>';
      }).catch(function (e) {
        console.warn("Question media metadata unavailable:", e);
        if (list && list.isConnected) list.innerHTML = '<p class="note bad">Could not load attached images: ' + esc(errorText(e)) + '</p>';
      }).finally(function () {
        panel.removeAttribute("data-loading");
      });
  }
  function enhanceAdmin() {
    if (location.hash !== "#account") return;
    var c = cloud();
    if (!c || !c.user || !c.sb) return;
    var items = document.querySelectorAll("#structured-library .library-source-item[data-library-key^='item-']");
    Array.prototype.forEach.call(items, function (node) {
      var id = (node.getAttribute("data-library-key") || "").slice(5);
      if (id && !node.querySelector(".library-media-panel")) mediaPanel(id, node.querySelector(".library-source-body") || node);
    });
  }
  function refreshAdmin() {
    enhanceAdmin();
    setTimeout(enhanceAdmin, 250);
  }
  document.addEventListener("click", function (e) {
    var upload = e.target.closest("[data-library-media-upload]");
    if (upload) {
      var itemId = upload.getAttribute("data-library-media-upload"), c = cloud();
      if (!c || !c.sb || !c.user || busy[itemId]) return;
      var fileInput = document.getElementById("library-media-file-" + itemId);
      var altInput = document.getElementById("library-media-alt-" + itemId);
      var capInput = document.getElementById("library-media-caption-" + itemId);
      var file = fileInput && fileInput.files && fileInput.files[0];
      var alt = altInput ? altInput.value.trim() : "";
      if (!file) { toast("Choose an image file first.", true); return; }
      if (!extension(file) || file.size > 5242880) { toast("Choose a JPEG, PNG, WebP or GIF image no larger than 5 MB.", true); return; }
      if (alt.length < 3) { toast("Add an accessible description of the image.", true); return; }
      busy[itemId] = true; upload.disabled = true;
      var path = itemId + "/" + (window.crypto && crypto.randomUUID ? crypto.randomUUID() : String(Date.now()) + "-" + Math.random().toString(36).slice(2)) + "." + extension(file);
      var uploaded = false, stage = "Checking attachment order", nextSortOrder = 0;
      c.sb.from("library_item_media").select("sort_order").eq("item_id", itemId)
        .order("sort_order", { ascending: false }).limit(1)
        .then(function (r) {
          if (r.error) throw r.error;
          var rows = r.data || [];
          nextSortOrder = rows.length ? Number(rows[0].sort_order) + 1 : 0;
          if (!Number.isSafeInteger(nextSortOrder) || nextSortOrder > 2147483647) {
            throw new Error("This question has reached the maximum supported image order.");
          }
          stage = "Storage upload";
          return c.sb.storage.from(bucket).upload(path, file, { contentType: file.type, upsert: false });
        }).then(function (r) {
          if (r && r.error) throw r.error;
          uploaded = true;
          stage = "Saving attachment record";
          return c.sb.from("library_item_media").insert({
            item_id: itemId, media_kind: "image", sort_order: nextSortOrder,
            storage_path: path, file_name: file.name, mime_type: file.type, byte_size: file.size,
            alt_text: alt, caption: capInput && capInput.value.trim() || null, status: "draft"
          });
        }).then(function (r) {
          if (r.error) throw r.error;
          toast("Image uploaded and attached as a draft. It will appear to learners only when published.");
          if (fileInput) fileInput.value = "";
          var host = document.querySelector("[data-library-key='item-" + itemId + "'] .library-source-body") ||
            document.querySelector("[data-library-key='item-" + itemId + "']");
          if (host) { var panel = host.querySelector(".library-media-panel"); if (panel) panel.removeAttribute("data-loading"); mediaPanel(itemId, host); }
        }).catch(function (err) {
          var detail = errorText(err);
          console.error("Question image upload failed during " + stage + ":", err);
          if (uploaded) {
            return c.sb.storage.from(bucket).remove([path]).then(function (cleanup) {
              if (cleanup.error) {
                console.error("Orphaned question image could not be removed:", cleanup.error);
                toast(stage + " failed: " + detail + ". The uploaded file could not be cleaned up; contact an administrator.", true);
              } else {
                toast(stage + " failed: " + detail + ". The incomplete upload was cleaned up; no attachment was saved.", true);
              }
            }).catch(function (cleanupError) {
              console.error("Question image cleanup failed:", cleanupError);
              toast(stage + " failed: " + detail + ". Cleanup also failed: " + errorText(cleanupError), true);
            });
          }
          toast(stage + " failed: " + detail, true);
        }).finally(function () { busy[itemId] = false; upload.disabled = false; });
      return;
    }
    var preview = e.target.closest("[data-library-media-preview]");
    if (preview) {
      var c2 = cloud(), mediaId = preview.getAttribute("data-library-media-preview");
      c2.sb.from("library_item_media").select("storage_path,alt_text").eq("id", mediaId).single()
        .then(function (r) { if (r.error) throw r.error; return signed(c2.sb, r.data.storage_path).then(function (url) { window.open(url, "_blank", "noopener"); }); })
        .catch(function (err) { toast(err.message || "Could not preview image.", true); });
      return;
    }
    var publish = e.target.closest("[data-library-media-publish]");
    if (publish) {
      var c3 = cloud(), mid = publish.getAttribute("data-library-media-publish"), itemId2 = publish.getAttribute("data-item");
      if (!window.confirm("Publish this image? It will be available to learners only when its source question is published and rights-cleared.")) return;
      publish.disabled = true;
      c3.sb.from("library_items").select("status,collection_id").eq("id", itemId2).single()
        .then(function (r) {
          if (r.error) throw r.error;
          if (r.data.status !== "published") throw new Error("Publish the source question first.");
          return c3.sb.from("library_item_media").update({ status: "published" }).eq("id", mid);
        }).then(function (r) { if (r.error) throw r.error; toast("Question image published."); var host = document.querySelector("[data-library-key='item-" + itemId2 + "'] .library-source-body"); if (host) { var panel = host.querySelector(".library-media-panel"); if (panel) panel.removeAttribute("data-loading"); mediaPanel(itemId2, host); } })
        .catch(function (err) { toast(err.message || "Could not publish image.", true); publish.disabled = false; });
    }
  }, true);
  var observer = new MutationObserver(function () {
    if (location.hash === "#account") enhanceAdmin();
    if (location.hash === "#library") renderLearnerMedia();
  });
  observer.observe(document.documentElement, { childList: true, subtree: true });
  window.addEventListener("hashchange", function () {
    if (location.hash === "#account") refreshAdmin();
    if (location.hash === "#library") setTimeout(renderLearnerMedia, 300);
  });
  setTimeout(function () { enhanceAdmin(); renderLearnerMedia(); }, 500);
})();
import React, { useMemo, useState } from "react";
import type { PostDoc, CommentDoc } from "../../types";
import { listComments, createComment, hidePostApi, unhidePostApi, deletePost } from "../../services/api";

type Props = {
  post: PostDoc;
  onStatusChange?: (id: string, status: "active" | "hidden") => void;
  onDelete?: (id: string) => void;
};

function formatDT(s?: string) {
  if (!s) return "—";
  try { return new Date(s).toLocaleString(); } catch { return s; }
}

const badge: React.CSSProperties = {
  display: "inline-block",
  padding: "2px 8px",
  borderRadius: 999,
  fontSize: 12,
  lineHeight: 1.4,
  border: "1px solid transparent",
};

const tagPill: React.CSSProperties = {
  display: "inline-block",
  padding: "2px 6px",
  borderRadius: 6,
  fontSize: 12,
  background: "#f1f5f9",
  border: "1px solid #e2e8f0",
  color: "#334155",
};

const card: React.CSSProperties = {
  padding: 16,
  border: "1px solid #e5e7eb",
  borderRadius: 12,
  background: "#fff",
};

const linkBtn: React.CSSProperties = {
  background: "transparent",
  border: "none",
  color: "#2563eb",
  fontSize: 13,
  padding: 0,
  cursor: "pointer",
};

const linkBtnDanger: React.CSSProperties = {
  ...linkBtn,
  color: "#b91c1c",
};

export default function PostCard({ post, onStatusChange, onDelete }: Props) {
  const [expanded, setExpanded] = useState(false);
  const [loading, setLoading] = useState(false);
  const [err, setErr] = useState<string | null>(null);
  const [comments, setComments] = useState<CommentDoc[]>([]);
  const [nextCursor, setNextCursor] = useState<string | undefined>(undefined);
  const [text, setText] = useState("");

  const access = post.visibility?.access || "public";
  const visStyle = access === "public"
    ? { ...badge, background: "#ecfdf5", color: "#065f46", borderColor: "#a7f3d0" }
    : { ...badge, background: "#fff7ed", color: "#9a3412", borderColor: "#fed7aa" };

  const created = useMemo(() => formatDT(post.created_at || post.timestamp), [post]);
  const updated = useMemo(() => formatDT(post.updated_at), [post]);

  async function toggleComments() {
    setExpanded(v => !v);
    if (!expanded && comments.length === 0 && !loading) {
      setLoading(true);
      setErr(null);
      try {
        const res = await listComments(post._id, 5);
        setComments(res.items || []);
        setNextCursor(res.nextCursor);
      } catch (e: any) {
        setErr(e?.message || "Failed to load comments");
      } finally {
        setLoading(false);
      }
    }
  }

  async function submitComment() {
    const t = text.trim();
    if (!t) return;
    try {
      const c = await createComment(post._id, t);
      setComments(prev => [c, ...prev]);
      setText("");
    } catch (e: any) {
      setErr(e?.message || "Failed to post comment");
    }
  }

  async function loadMore() {
    if (!nextCursor) return;
    try {
      const more = await listComments(post._id, 5, nextCursor);
      setComments(prev => [...prev, ...(more.items || [])]);
      setNextCursor(more.nextCursor);
    } catch (e: any) {
      setErr(e?.message || "Failed to load");
    }
  }

  async function onHide() {
    const old = post.status;
    try {
      await hidePostApi(post._id);
      onStatusChange?.(post._id, "hidden");
    } catch (e: any) {
      setErr(e?.message || "Hide failed");
      onStatusChange?.(post._id, old as any);
    }
  }
  async function onUnhide() {
    const old = post.status;
    try {
      await unhidePostApi(post._id);
      onStatusChange?.(post._id, "active");
    } catch (e: any) {
      setErr(e?.message || "Unhide failed");
      onStatusChange?.(post._id, old as any);
    }
  }
  async function onDeleteClick() {
    if (!window.confirm("Delete this post? This cannot be undone.")) return;
    try {
      await deletePost(post._id);
      onDelete?.(post._id);
    } catch (e: any) {
      setErr(e?.message || "Delete failed");
    }
  }

  return (
    <div style={card}>
      <div style={{ display: "flex", alignItems: "flex-start", gap: 12, justifyContent: "space-between" }}>
        <div style={{ display: "grid", gap: 4 }}>
          <div style={{ fontWeight: 600 }}>{post.name || "—"}</div>
          <div style={{ fontSize: 12, color: "#6b7280" }}>uid: {post.uid || "—"}</div>
        </div>
        <div style={{ display: "flex", alignItems: "center", gap: 8, flexWrap: "wrap" }}>
          {post.posted_as?.label && <span style={tagPill}>{post.posted_as.label}</span>}
          <span style={visStyle}>{access}</span>
          <div style={{ fontSize: 12, color: "#6b7280" }}>Created {created}</div>
          {post.updated_at && post.updated_at !== post.created_at && (
            <div style={{ fontSize: 12, color: "#6b7280" }}>• Updated {updated}</div>
          )}
        </div>
      </div>

      <div style={{ marginTop: 8, whiteSpace: "pre-wrap" }}>{post.message}</div>

      {Array.isArray(post.media) && post.media.length > 0 && (
        <div style={{ display: "grid", gridTemplateColumns: "repeat(auto-fill, minmax(120px, 1fr))", gap: 8, marginTop: 10 }}>
          {post.media.map((url, i) => (
            <a key={i} href={url} target="_blank" rel="noreferrer" style={{ display: "block", borderRadius: 8, overflow: "hidden", border: "1px solid #e5e7eb" }}>
              <img src={url} alt="media" style={{ width: "100%", height: 120, objectFit: "cover", display: "block" }} />
            </a>
          ))}
        </div>
      )}

      <div style={{ display: "flex", alignItems: "center", gap: 12, marginTop: 12 }}>
        <div style={{ fontSize: 12, color: "#334155" }}>Likes: {post.likes ?? 0}</div>
        <button onClick={toggleComments} style={linkBtn}>
          Comments {(post as any).comment_count ? `(${(post as any).comment_count})` : ''}
        </button>
        <div style={{ marginLeft: "auto" }} />
        {post.status === "hidden" ? (
          <button onClick={onUnhide} style={linkBtn}>Unhide</button>
        ) : (
          <button onClick={onHide} style={linkBtn}>Hide</button>
        )}
        <button onClick={onDeleteClick} style={linkBtnDanger}>Delete</button>
      </div>

      {err && <div style={{ marginTop: 8, color: "#b91c1c" }}>{err}</div>}

      {expanded && (
        <div style={{ marginTop: 12 }}>
          <div style={{ display: "flex", gap: 8, marginBottom: 8 }}>
            <input
              value={text}
              onChange={e => setText(e.target.value)}
              placeholder="Add a comment"
              style={{ flex: 1, padding: "8px 10px", border: "1px solid #e5e7eb", borderRadius: 8 }}
            />
            <button onClick={submitComment} style={linkBtn}>Post</button>
          </div>
          <div style={{ display: "grid", gap: 8 }}>
            {loading && <div style={{ color: "#6b7280" }}>Loading…</div>}
            {comments.map(c => (
              <div key={c.id || c._id} style={{ padding: 10, background: "#fff", border: "1px solid #eee", borderRadius: 8 }}>
                <div style={{ whiteSpace: "pre-wrap" }}>{c.text}</div>
                <div style={{ fontSize: 12, color: "#6b7280", marginTop: 4 }}>{formatDT(c.createdAt)}</div>
              </div>
            ))}
            {nextCursor && (
              <button onClick={loadMore} style={linkBtn}>Load more</button>
            )}
          </div>
        </div>
      )}
    </div>
  );
}

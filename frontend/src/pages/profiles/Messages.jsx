import { useEffect, useRef, useState } from "react";
import { sessionRequest } from "../../services/profileApi";
import { Link, useLocation } from "react-router-dom";
import "./messages.css";

async function request(path, method, body) {
  const response = await sessionRequest("/messages/" + path, method, body);
  if (response.status === 401) window.location.replace("/signin");
  if (!response.ok) throw new Error("Could not reach this conversation. Please try again.");
  return response.json();
}

function useMailbox(path, revision = 0) {
  const [result, setResult] = useState({});
  useEffect(() => {
    let active = true;
    let timeout;
    async function refresh() {
      try {
        const data = await request(path);
        if (active) setResult({ path, data });
      } catch (error) {
        if (active) setResult(previous => ({ path, data: previous.path === path ? previous.data : undefined, error: error.message }));
      } finally {
        if (active) timeout = setTimeout(refresh, 4000);
      }
    }
    refresh();
    return () => { active = false; clearTimeout(timeout); };
  }, [path, revision]);
  return result.path === path ? result : {};
}

export function RecentMessages() {
  const { data, error } = useMailbox("contacts");
  const recent = data?.filter(person => person.preview).slice(0, 3);
  return <>{error && <p role="alert">{error}</p>}
    {recent?.map(person => <article className="activity-row" key={person.id}><h3>{person.name}</h3><p>{person.preview}</p></article>)}
    {!error && !recent?.length && <p className="activity-empty">{data ? "No messages yet." : "Loading messages…"}</p>}
  </>;
}

const initials = (name = "") => name.split(" ").map(word => word[0]).join("").slice(0, 2).toUpperCase();
const Avatar = ({ name }) => <span className="dm-avatar" aria-hidden="true">{initials(name)}</span>;

function Conversation({ peer, user, onSent }) {
  const [revision, setRevision] = useState(0);
  const { data, error } = useMailbox(String(peer.id), revision);
  const [draft, setDraft] = useState("");
  const [sending, setSending] = useState(false);
  const [failure, setFailure] = useState("");
  const list = useRef(null);
  useEffect(() => {
    if (list.current) list.current.scrollTop = list.current.scrollHeight;
  }, [data?.length]);

  async function send(event) {
    event.preventDefault();
    if (sending || !draft.trim()) return;
    setSending(true);
    setFailure("");
    try {
      await request(String(peer.id), "POST", { content: draft.trim() });
      setDraft("");
      setRevision(value => value + 1);
      onSent();
    } catch (issue) { setFailure(issue.message); }
    finally { setSending(false); }
  }

  return <section className="dm-thread">
    <header className="dm-head"><Avatar name={peer.name}/><h2>{peer.name || "Conversation"}</h2></header>
    {error && <p role="alert">{error}</p>}
    <div className="dm-history" ref={list} role="log" aria-label="Conversation">
      {data?.map(message => <article key={message.id} className={message.senderId === user.id ? "dm-mine" : "dm-theirs"}>
        <strong>{message.senderId === user.id ? "You" : peer.name}</strong>
        <p>{message.content}</p><time dateTime={message.sentAt}>{new Date(message.sentAt).toLocaleString()}</time>
      </article>)}
      {!error && !data?.length && <p>{data ? "Send the first message." : "Loading conversation…"}</p>}
    </div>
    <form onSubmit={send}><textarea aria-label="Message" placeholder="Write a message" rows={1} maxLength={2000} value={draft}
      onKeyDown={e => { if (e.key === "Enter" && !e.shiftKey && !e.nativeEvent.isComposing) { e.preventDefault(); e.currentTarget.form.requestSubmit(); } }} disabled={sending} onChange={e => setDraft(e.target.value)}/>
      {failure && <p role="alert">{failure}</p>}<button disabled={sending || !draft.trim()}>{sending ? "Sending…" : "Send"}</button>
    </form>
  </section>;
}

export default function Messages({ user }) {
  const { state } = useLocation();
  const [selected, setSelected] = useState(state?.contactId ?? null);
  const [query, setQuery] = useState("");
  const [revision, setRevision] = useState(0);
  const { data, error } = useMailbox("contacts", revision);
  const role = user.role === "DEVELOPER" ? "developers and recruiters" : "developers";
  const matches = data?.filter(person => person.name.toLowerCase().includes(query.trim().toLowerCase()));
  const peer = data?.find(person => person.id === selected);
  return <section className="dm"><div className="dm-layout">
    <div className="dm-contacts"><Link className="dm-back" to={user.role === "DEVELOPER" ? "/developer-dashboard" : "/recruiter-dashboard"}>← Back to dashboard</Link><h1>Messages</h1><input type="search" aria-label={"Search " + role} placeholder={"Search " + role} value={query} onChange={e => setQuery(e.target.value)}/>
      {error && <p role="alert">{error}</p>}
      {!error && !matches?.length && <p>{data ? "No matching accounts." : "Loading contacts…"}</p>}
      {matches?.map(person => <button type="button" aria-pressed={selected === person.id} key={person.id} onClick={() => setSelected(person.id)}>
        <Avatar name={person.name}/>
        <span><strong>{person.name || "Account " + person.id}</strong><small>{person.preview || "No messages yet"}</small></span>
      </button>)}
    </div>
    {peer ? <Conversation key={peer.id} user={user} peer={peer} onSent={() => setRevision(value => value + 1)}/>
      : <p className="dm-prompt">Choose a contact to read or start a conversation.</p>}
    {peer && <aside className="dm-profile">
      <Avatar name={peer.name}/><strong>{peer.name}</strong><span>{user.role === "DEVELOPER" ? "Recruiter" : "Developer"}</span>
    </aside>}
  </div></section>;
}

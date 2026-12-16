import { Link } from "react-router-dom";
import styles from "./Logo.module.css";

export default function Logo() {
  return (
    <Link to="/" className={styles.logo} aria-label="DevOnDeck home">
      <svg width="27" height="27" viewBox="0 0 27 27" aria-hidden="true">
        <g transform="rotate(-8 13.5 13.5)" stroke="currentColor" strokeOpacity=".25">
          <rect x="4" y="4" width="19" height="7" rx="2" fill="#C4DAE8" />
          <rect x="4" y="10" width="19" height="7" rx="2" fill="#FEEFB8" />
          <rect x="4" y="16" width="19" height="7" rx="2" fill="currentColor" />
        </g>
      </svg>
      <span className={styles.name}>Dev<em>On</em>Deck</span>
    </Link>
  );
}

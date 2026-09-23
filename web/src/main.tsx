import ReactDOM from "react-dom/client";
import App from "./App";
import "@fontsource-variable/inter";
// Bundled, not loaded from a CDN: a NUI page has no guaranteed internet access, and
// without the icon font every option in the menu renders as an empty box.
import "@fortawesome/fontawesome-free/css/all.min.css";
import "./css/main.css";

ReactDOM.createRoot(document.getElementById("root")!).render(<App />);

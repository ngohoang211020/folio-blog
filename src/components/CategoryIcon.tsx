import {
  Binary,
  Blocks,
  Cloud,
  Coffee,
  Container,
  Database,
  Folder,
  GitBranch,
  Languages,
  Layout,
  Network,
  Server,
  Sparkles,
} from "lucide-react";

export function CategoryIcon({
  icon,
  className = "h-4 w-4",
}: {
  icon?: string;
  className?: string;
}) {
  switch (icon) {
    case "server":
      return <Server className={className} />;
    case "layout":
      return <Layout className={className} />;
    case "container":
      return <Container className={className} />;
    case "network":
      return <Network className={className} />;
    case "cloud":
      return <Cloud className={className} />;
    case "sparkles":
      return <Sparkles className={className} />;
    case "coffee":
      return <Coffee className={className} />;
    case "database":
      return <Database className={className} />;
    case "binary":
      return <Binary className={className} />;
    case "git-branch":
      return <GitBranch className={className} />;
    case "blocks":
      return <Blocks className={className} />;
    case "languages":
      return <Languages className={className} />;
    default:
      return <Folder className={className} />;
  }
}

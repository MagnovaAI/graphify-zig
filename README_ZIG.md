# graphify-zig

A Zig implementation of graphify - a code analysis tool that builds knowledge graphs from Zig codebases.

## Current Status

This is a minimal viable implementation that focuses on Zig code analysis only. It includes:

- **File detection**: Scans directories for `.zig` files
- **AST extraction**: Extracts functions and structs from Zig source files
- **Graph building**: Constructs a knowledge graph from extracted nodes and edges
- **Analysis**: Identifies high-degree nodes (god nodes)
- **JSON export**: Exports the graph to `graphify-out/graph.json`

## Limitations

Compared to the Python version, this Zig implementation currently lacks:

- Multi-language support (Zig only)
- Tree-sitter integration (uses simple regex-based parsing)
- LLM-based semantic extraction
- Community detection (Leiden clustering)
- HTML visualization
- Video/audio transcription
- Platform integrations (Claude Code, Cursor, etc.)
- Git hooks
- Watch mode
- MCP server

## Building

```bash
zig build
```

## Running

```bash
zig build run -- <path>
```

Example:
```bash
zig build run -- ./src
```

## Testing

```bash
zig build test
```

## Output

The tool creates a `graphify-out/` directory with:
- `graph.json` - The knowledge graph in JSON format

## Future Work

- Integrate tree-sitter for proper AST parsing
- Add call graph extraction
- Implement community detection algorithm
- Add HTML visualization
- Support more Zig language features (enums, unions, etc.)

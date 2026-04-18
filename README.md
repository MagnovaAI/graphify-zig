# Graphify-Zig

A high-performance Zig implementation of Graphify - a code analysis tool that builds knowledge graphs from codebases.

## Features

- **Multi-language support**: Zig, Python, JavaScript, TypeScript, Go, Rust, Java, C++, C#, PHP, Ruby, Swift, Kotlin, Scala, Elixir, Julia, and more
- **AST extraction**: Uses tree-sitter for accurate parsing across languages
- **Graph building**: Constructs knowledge graphs with nodes (functions, structs, classes) and edges (calls, imports, references)
- **Analysis**: Identifies god nodes, calculates degrees, and generates reports
- **Export formats**: JSON and HTML visualization
- **Caching**: Intelligent caching for incremental analysis
- **MCP server**: Model Context Protocol server for AI agent integration
- **CLI**: Full-featured command-line interface

## Requirements

- Zig 0.15.2 or later

## Building

```bash
zig build
```

## Running

```bash
# Analyze a directory
zig build run -- analyze <path>

# Export to JSON
zig build run -- export <path> -o graph.json

# Generate HTML visualization
zig build run -- html <path> -o graph.html

# Run MCP server
zig build run -- mcp
```

## Testing

```bash
zig build test
```

## Installation

```bash
zig build install
```

## License

MIT License - see LICENSE file

## Contributing

This is the Zig port of the original Python Graphify project. The Python version remains the primary codebase with the latest features. This Zig implementation focuses on performance and native execution.

## Status

- ✅ Core graph operations
- ✅ Multi-language AST parsing
- ✅ JSON/HTML export
- ✅ Caching
- ✅ MCP server
- ✅ CLI with all commands
- ✅ Comprehensive test suite (23/29 tests passing)

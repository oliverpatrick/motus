# ENet Direct Join Design

## Goal

When Steam is unavailable, let players join an ENet host by entering a complete endpoint such as `localhost:9999` or `127.0.0.1:9999` instead of showing that game discovery is unavailable.

## UI

The Co-op tab keeps the existing Steam lobby browser when Steam is available. In ENet mode it shows one `ADDRESS:PORT` field and a `JOIN` button, and hides the discovery-only Refresh button. The field accepts hostnames or IPv4 addresses followed by a required port.

## Connection Flow

The multiplayer menu splits the endpoint at its final colon and validates that both the host and a port from 1 through 65535 are present. Invalid input stays on the menu and displays an inline error. Valid input calls `NetworkManager.join_session()` with the full endpoint.

`NetworkManager` passes ENet endpoints to `ENetNetworking`, which parses the validated host and port before calling `ENetMultiplayerPeer.create_client()`. Existing join success, scene transition, and connection error behavior remains unchanged. Steam lobby IDs remain unaffected.

## Testing

The focused multiplayer-menu test verifies that ENet mode exposes the endpoint field and Join button instead of the unavailable-discovery message, rejects malformed endpoints, and accepts a valid `localhost:9999` endpoint. Existing Steam and ENet smoke checks continue to cover their respective networking paths.

## Scope

This adds direct joining only. ENet discovery, saved/recent servers, IPv6 endpoint syntax, and a master server remain out of scope.

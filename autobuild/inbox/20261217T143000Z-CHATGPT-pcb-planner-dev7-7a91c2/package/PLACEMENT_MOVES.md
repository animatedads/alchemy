# Placement moves

PCBBoard~movePlacement(placement, x, y, rotation) checks board membership,
numeric inputs, orthogonal rotation, board bounds for the origin and pad
centres, and rejects any placement referenced by a track. It returns the
same placement after mutation. Existing routes are never silently moved.
A successful move is not clearance or manufacturing approval. Run the
board verifier after editing. PCBPlacement~relocate is an implementation
method; callers should use the board operation.

---
type: llm
focus: trace
weight: 1
---

The invertibility proof follows the Lean route: replace M by max(M,0), bound the operator norm of V^n by M'^n/n!, pick n with norm of V^n below 1 so that 1 - V^n is invertible, and deduce invertibility of 1 - V from the factorization 1 - V^n = (1 - V)(1 + V + ... + V^(n-1)) with commuting factors. It does not instead sum the Neumann series of V directly.

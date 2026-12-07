# Open Dylan bugs?

Things in Open Dylan that seem to disagree with the DRM, or just seem wrong. Each one has a reproduction and what we found out about it.

## 1. A limited stretchy vector isn't an instance of the matching limited vector type

Seen in Open Dylan 2026.2 (aarch64-darwin), on day 6.

**What happens:** a `limited(<stretchy-vector>, of: <node>)` is not an instance of `limited(<vector>, of: <node>)`. So returning one from a function declared `=> (v :: limited(<vector>, of: <node>))` fails a type check at runtime. The compiler gives no warning.

```dylan
define class <node> (<object>) end;

define function f () => (v :: limited(<vector>, of: <node>))
  let sv = make(limited(<stretchy-vector>, of: <node>));
  add!(sv, make(<node>));
  sv
end;

subtype?(<stretchy-vector>, <vector>)          // => #t
instance?(make(limited(<stretchy-vector>, of: <node>)),
          limited(<vector>, of: <node>))      // => #f
f()
// error: {<stretchy-element-type-vector>: {<node>}} is not of type {<limited-vector-type>}
```

**What the DRM says:** an object X is an instance of `limited(C, of: T, size: S)` "if and only if all of the following are true" ([Limited Collection Types](https://opendylan.org/books/drm/Limited_Collection_Types)):

- "`object-class(X)` is a subclass of C." The stretchy vector passes: `<stretchy-vector>`'s superclasses are `<vector> <stretchy-collection>`.
- "X's size matches S". It passes, because no `size:` was given.
- "If X is an instance of `<stretchy-collection>` then S must be `#f`." It passes.
- "The element type of X is equivalent to T". It passes, with `<node>` on both sides.

So by the DRM, `instance?` should return `#t`. The subtype rules agree: C₁ is a subclass of C₂, the sizes are compatible, and the element types are equivalent.

**Probable cause:** the DRM says `make` on `limited(<vector>, of: T)` returns the same kind of thing as `make` on `<simple-vector>`, i.e. a fixed-size vector. Open Dylan seems to let that also decide what the type accepts: `limited(<vector>, ...)` becomes a `<limited-vector-type>` that only matches its own fixed-size class.

**Related discussion:** I found no report of this exact case. Nearby:

- [opendylan#1292](https://github.com/dylan-lang/opendylan/issues/1292) (open): a different `instance?` failure with limited vectors. A test-suite comment (Hannes Mehnert, 2012) blames "limited-vector being ill-defined".
- [opendylan#1110](https://github.com/dylan-lang/opendylan/issues/1110) (open): the collections protocol for limited collections, and the limits of `type-for-copy`.
- [DEP-0007](https://opendylan.org/proposals/dep-0007-collection-type-safety.html): a proposal for type-safe limited collections, only partly implemented.

**Workarounds:**

- Declare what you actually build: `limited(<stretchy-vector>, of: <node>)`.
- Convert at the end with `as(limited(<vector>, of: <node>), sv)`. This makes a copy.
- Use a looser type such as `<vector>` or `<sequence>`.

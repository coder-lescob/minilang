# A mini programming Language

`minilang` is a mini programming language which is low level and unsafe. 

---

It has not link whatsoever with any other project called `minilang` and if they have the same name that is not my fault I did not know that they existed.

## Syntax

Like most programming languages `minilang` has variables. However, due to it rudimentary nature and for simplicity sake they are all treated as an array of bytes.

Firstly you must declare your variables with the keyword `alloc`.

```mini
alloc x: 8 // allocates a quad word (aka a 64 bits integer)
```

As you can see this will allocate 8 bytes but where ? Well on the stack. Each `alloc` must be paired with a `drop` to free the memory on the stack, drop should delete the allocated variables. Obviously you can allocate multiple variables at once with a single `alloc` using:

```mini
alloc x: 8, y: 8 // allocates 2 quad words called x and y
```

Thus when you then say `drop` x and y are both dropped from the stack. Use the `@` operator to get the variable's nth byte. You can set it, read it and do all sort of math with it. The raw variable name is a pointer to the variable.

```mini
alloc x: 8, y: 8
  x@0 = 5 // lowest byte is set to 5
  y@0 = x@0 + 6 // the lowest byte of y is set to 5 + 6 = 11
drop
```

If statements are simple. They only allow one condition then they end at the end keyword.

```mini
alloc x: 8
  if x@0 > 2
    // do whatever you need with x
  end
drop
```

Functions are simple. They allow parameters which are always references to the given arguments meaning they can act like return values. Functions end at the `ret` keyword.

```mini
fun f: x: 8, y: 8
  y@0 = 5 // returns 5 at the lowest byte of y
ret
```

Then functions can be called with the call keyword. The call mimic function signature just with `call` instead of `fun`.

```mini
alloc x: 8, y: 8
  call f: x, y // calls f, now y@0 is equal to 5
drop
```

Loops, use the `loop` keyword to make an infinite loop. They end at the `end` keyword or when they hit the `break` keyword. They also skip the end of the current iteration with the keyword `continue`.

```
loop
  // loops indefiniely.
  if 1 == 0
    break
  end
end
```

That's it. Well not exactly the language support inline assembly starting with `asm`:

```mini
alloc x: 8
  asm movq $0, x // x acts like the address of x
drop
```

Congrats you learned a programming language.

## contributions

This is an educational project **only** as such any use of AI is banned of use in the `minilang compiler` however nothing is stopping you from writing programs in `minilang` with AI which is up to you, but seriously it's not serious enough to do that kind of stuff.

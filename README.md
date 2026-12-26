# A mini programming Language

`minilang` is a mini programming language which is low level and unsafe.

- [x] extract numbers and operators tokens from input stream
- [x] extract the keywords tokens from input stream
- [x] add identifiers tokens
- [x] parse arithmetic
- [x] emit arithmetic naively
- [ ] emit arithmetic better
- [ ] allocating and drop variables
- [ ] make variables be usable in arithmetic (just bytes for now)
- [ ] implement all kind of arithmetic pointer arithmetic, quad, etc...
- [ ] implement if statements
- [ ] implement loops
- [ ] Turing completeness
- [ ] implement functions
- [ ] add some kind of macro system
- [ ] self hosting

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
alloc x: 8 y: 8 // allocates 2 quad words called x and y
```

Thus when you then say `drop` x and y are both dropped from the stack. Use the `@` operator to get an offset into the variable. Use an indicator before the variable like `byte`, `word`, `double` or `quad` to indicate the kind of access and arithmetic done. Use the indicator `ptr` to do pointer arithmetic with the variables, the raw variable name is sugar for offset 0.

```mini
alloc x: 8 y: 8
  byte x = 5 // lowest byte is set to 5
  word y@6 = 0xFF00 // set the highest word of y to 0xFF00
  quad y@0 = quad y@6 | (quad x + 6) // y is set to FF 00 00 00 00 00 00 0b
  quad  y = ptr x // now y is a pointer to the 1st byte of x
drop
```

If statements are simple. They only allow one condition then they end at the end keyword they can have an else with the keyword `else`

```mini
alloc x: 8
  if quad x > 2
    // do whatever you need with x
  else
    // do whatever otherwise
  end
drop
```

Functions are simple. They allow parameters which are always references to the given arguments meaning they can act like return values. Functions end at the `ret` keyword.

```mini
fun f: x: 8 y: 8
  byte y = 5 // returns 5 at the lowest byte of y
ret
```

Then functions can be called with the call keyword. The call mimic function signature just with `call` instead of `fun`. When calling a function the arguments are push onto the stack then when the function end they get pop onto where they originated, making effectively the promised references.

```mini
alloc x: 8 y: 8
  call f: x y // calls f, now y is equal to 5
drop
```

Loops, use the `loop` keyword to make an infinite loop. They end at the `end` keyword or when they hit the `break` keyword. They also skip the end of the current iteration with the keyword `continue`.

```
loop
  // loops indefiniely.
  if 1 == 0
    break
  else
    continue
  end
end
```

That's it. Well not exactly the language support inline assembly starting with `asm`:

```mini
alloc x: 8
  asm movq $0, x@0 // x@0 is pointing towards the 1st byte of x, equivalent to `quad x@0 = 0`
drop
```

Congrats you learned a programming language.

## contributions

This is an educational project **only** as such any use of AI is banned of use in the `minilang compiler` however nothing is stopping you from writing programs in `minilang` with AI which is up to you, but seriously it's not serious enough to do that kind of stuff.


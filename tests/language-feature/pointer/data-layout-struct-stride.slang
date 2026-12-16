//TEST:SIMPLE(filecheck=SPIRV):-stage compute -entry computeMain -target spirv-asm

// A struct whose `uint64_t` member forces an 8-byte base alignment, but whose
// last declared field ends at offset 28. The std430 rules round the struct's
// stride up to the next multiple of its base alignment, so a field that
// follows the struct inside a parent struct must start at offset 32.
//
// Dereferencing a LayoutPtr into a local value triggers natural-layout
// queries on the storage type during SPIRV emission. Those queries cache
// their result in additional decorations on the type, which used to make the
// emitter pick the wrong layout rules for the member offsets, placing
// `Parent.after` at offset 28.
// SPIRV: OpMemberDecorate %Inner_std430 0 Offset 0
// SPIRV: OpMemberDecorate %Inner_std430 1 Offset 4
// SPIRV: OpMemberDecorate %Inner_std430 2 Offset 8
// SPIRV: OpMemberDecorate %Inner_std430 3 Offset 16
// SPIRV: OpMemberDecorate %Inner_std430 4 Offset 20
// SPIRV: OpMemberDecorate %Inner_std430 5 Offset 24
// SPIRV: OpMemberDecorate %Parent_std430 0 Offset 0
// SPIRV: OpMemberDecorate %Parent_std430 1 Offset 32

struct Inner
{
    uint a;
    uint b;
    uint64_t ptr;
    int c;
    int d;
    int e;
};

struct Parent
{
    Inner inner;
    uint after;
};

cbuffer Constants
{
    LayoutPtr<Parent, Std430DataLayout> d;
}

[numthreads(1, 1, 1)]
void computeMain()
{
    // Reading the whole struct into a local variable forces the storage type
    // to be emitted for a value copy, which is where the wrong offsets used
    // to surface.
    Parent k = *d;
    d.after = uint(k.inner.e) + 1u;
}

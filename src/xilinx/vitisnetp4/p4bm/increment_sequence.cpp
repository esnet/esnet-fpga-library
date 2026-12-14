#include <bm/bm_sim/actions.h>
#include <bm/bm_sim/extern.h>

using bm::ActionPrimitive;
using bm::ExternType;

#ifdef P4BM_EXTERN_FIELD_ARGS
using SequenceArgument = bm::Field;
#else
using SequenceArgument = bm::Header;
#endif

class increment_sequence : public ExternType {
public:
  BM_EXTERN_ATTRIBUTES {}

  void apply(const SequenceArgument &input, SequenceArgument &output) {
#ifdef P4BM_EXTERN_FIELD_ARGS
    const auto &input_field = input;
    auto &output_field = output;
#else
    const auto &input_field = input.get_field(0);
    auto &output_field = output.get_field(0);
#endif
    output_field.set((input_field.get_uint() + 1u) & 0xffu);
  }
};

BM_REGISTER_EXTERN(increment_sequence);
BM_REGISTER_EXTERN_METHOD(increment_sequence, apply, const SequenceArgument &, SequenceArgument &);

#include <core.p4>
#include <xsa.p4>

header ethernet_t {
    bit<48> dst;
    bit<48> src;
    bit<16> ether_type;
}

header sequence_header_t {
    bit<8> value;
}

struct headers_t {
    ethernet_t ethernet;
    sequence_header_t sequence;
}

struct metadata_t {
    bit<8> unused;
}

struct sequence_arg_t {
    bit<8> value;
}

parser Parse(packet_in packet, out headers_t hdr,
             inout metadata_t meta, inout standard_metadata_t standard_meta) {
    state start {
        packet.extract(hdr.ethernet);
        packet.extract(hdr.sequence);
        transition accept;
    }
}

control Process(inout headers_t hdr, inout metadata_t meta,
                inout standard_metadata_t standard_meta) {
    UserExtern<sequence_arg_t, sequence_arg_t>(2) increment_sequence;
    sequence_arg_t input_arg;
    sequence_arg_t output_arg;

    action rewrite_sequence() {
        input_arg.value = hdr.sequence.value;
        increment_sequence.apply(input_arg, output_arg);
        hdr.sequence.value = output_arg.value;
    }

    apply {
        if (standard_meta.parser_error == error.NoError) {
            rewrite_sequence();
        } else {
            standard_meta.drop = 1;
        }
    }
}

control Deparse(packet_out packet, in headers_t hdr,
                inout metadata_t meta, inout standard_metadata_t standard_meta) {
    apply {
        packet.emit(hdr.ethernet);
        packet.emit(hdr.sequence);
    }
}

XilinxPipeline(Parse(), Process(), Deparse()) main;

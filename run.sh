export MSCCLPP_DEBUG="INFO"
export MSCCLPP_DEBUG_SUBSYS="ALL"

mpirun -np 2 -npernode 1 -hostfile hostfile ./test/mp_unit_tests -ip_port eth0:10.245.226.22:8414 --gtest_filter=IbPeerToPeerTest.SimpleSendRecv


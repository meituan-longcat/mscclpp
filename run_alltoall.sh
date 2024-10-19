log_dir="logs"
mkdir -p ${log_dir}
rm -f "${log_dir}/alltoall.txt"

# export MSCCLPP_DEBUG_FILE="logs/mscclpp_debug_file.txt"
# export MSCCLPP_DEBUG="TRACE"
# export CUDA_MODULE_LOADING=EAGER

for((k=0;k<3;k++));
do
    minBytes=3k
    maxBytes=4g
    mpirun --bind-to numa -np 8 ./build/test/mscclpp-test/alltoall_test_perf \
        -b ${minBytes} \
        -e ${maxBytes} \
        -G 10 \
        -n 30 \
        -w 10 \
        -f 2 \
        -k ${k} \
        --check 1\
        -o "${log_dir}/alltoall.txt"
done

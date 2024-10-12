log_dir="logs"
mkdir -p ${log_dir}
rm -f "${log_dir}/ar.txt"

for((k=0;k<8;k++));
do
    maxBytes=4g
    if ((k==2))
    then
        maxBytes=2g
    fi
    mpirun --bind-to numa -np 8 ./build/test/mscclpp-test/allreduce_test_perf \
        -b 3m \
        -e ${maxBytes} \
        -G 10 \
        -n 30 \
        -w 10 \
        -f 2 \
        -k ${k} \
        -o "${log_dir}/ar.txt"
done

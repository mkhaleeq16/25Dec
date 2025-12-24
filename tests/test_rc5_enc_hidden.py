import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, Timer, FallingEdge
import random

@cocotb.test()
async def test_rc5_basic_encryption(dut):
    """Test basic RC5 encryption with a known plaintext"""
    # Start clock
    clock = Clock(dut.clock, 10, units="ns")
    cocotb.start_soon(clock.start())
    
    # Reset
    dut.reset.value = 0
    dut.enc_start.value = 0
    dut.p.value = 0
    await Timer(20, units="ns")
    dut.reset.value = 1
    await RisingEdge(dut.clock)
    
    # Test case 1: Simple plaintext
    dut.p.value = 0xFFFF
    dut.enc_start.value = 1
    await RisingEdge(dut.clock)
    
    # Wait for encryption to complete
    timeout = 0
    while dut.enc_done.value == 0 and timeout < 50:
        await RisingEdge(dut.clock)
        timeout += 1
    
    assert dut.enc_done.value == 1, "Encryption did not complete"
    assert timeout < 50, "Encryption took too long"
    
    # Record the output for validation
    ciphertext = int(dut.c.value)
    dut._log.info(f"Test 1 - Plaintext: 0xFFFF, Ciphertext: 0x{ciphertext:04X}")
    
    # Deassert enc_start
    dut.enc_start.value = 0
    await RisingEdge(dut.clock)
    await RisingEdge(dut.clock)


@cocotb.test()
async def test_rc5_zero_plaintext(dut):
    """Test RC5 encryption with zero plaintext"""
    clock = Clock(dut.clock, 10, units="ns")
    cocotb.start_soon(clock.start())
    
    # Reset
    dut.reset.value = 0
    dut.enc_start.value = 0
    dut.p.value = 0
    await Timer(20, units="ns")
    dut.reset.value = 1
    await RisingEdge(dut.clock)
    
    # Test with zero plaintext
    dut.p.value = 0x0000
    dut.enc_start.value = 1
    await RisingEdge(dut.clock)
    
    # Wait for encryption to complete
    timeout = 0
    while dut.enc_done.value == 0 and timeout < 50:
        await RisingEdge(dut.clock)
        timeout += 1
    
    assert dut.enc_done.value == 1, "Encryption did not complete"
    ciphertext = int(dut.c.value)
    dut._log.info(f"Test 2 - Plaintext: 0x0000, Ciphertext: 0x{ciphertext:04X}")
    
    dut.enc_start.value = 0
    await RisingEdge(dut.clock)


@cocotb.test()
async def test_rc5_alternating_pattern(dut):
    """Test RC5 encryption with alternating bit pattern"""
    clock = Clock(dut.clock, 10, units="ns")
    cocotb.start_soon(clock.start())
    
    # Reset
    dut.reset.value = 0
    dut.enc_start.value = 0
    dut.p.value = 0
    await Timer(20, units="ns")
    dut.reset.value = 1
    await RisingEdge(dut.clock)
    
    # Test with alternating pattern
    dut.p.value = 0xAAAA
    dut.enc_start.value = 1
    await RisingEdge(dut.clock)
    
    # Wait for encryption to complete
    timeout = 0
    while dut.enc_done.value == 0 and timeout < 50:
        await RisingEdge(dut.clock)
        timeout += 1
    
    assert dut.enc_done.value == 1, "Encryption did not complete"
    ciphertext = int(dut.c.value)
    dut._log.info(f"Test 3 - Plaintext: 0xAAAA, Ciphertext: 0x{ciphertext:04X}")
    
    dut.enc_start.value = 0
    await RisingEdge(dut.clock)


@cocotb.test()
async def test_rc5_reset_behavior(dut):
    """Test reset behavior during encryption"""
    clock = Clock(dut.clock, 10, units="ns")
    cocotb.start_soon(clock.start())
    
    # Initial reset
    dut.reset.value = 0
    dut.enc_start.value = 0
    dut.p.value = 0
    await Timer(20, units="ns")
    dut.reset.value = 1
    await RisingEdge(dut.clock)
    
    # Check initial state
    assert dut.enc_done.value == 0, "enc_done should be 0 after reset"
    
    # Start encryption
    dut.p.value = 0x1234
    dut.enc_start.value = 1
    await RisingEdge(dut.clock)
    await RisingEdge(dut.clock)
    
    # Reset during encryption
    dut.reset.value = 0
    await RisingEdge(dut.clock)
    assert dut.enc_done.value == 0, "enc_done should be 0 during reset"
    
    # Release reset and try again
    dut.reset.value = 1
    await RisingEdge(dut.clock)
    dut.enc_start.value = 1
    await RisingEdge(dut.clock)
    
    # Wait for completion
    timeout = 0
    while dut.enc_done.value == 0 and timeout < 50:
        await RisingEdge(dut.clock)
        timeout += 1
    
    assert dut.enc_done.value == 1, "Encryption should complete after reset recovery"
    dut.enc_start.value = 0
    await RisingEdge(dut.clock)


@cocotb.test()
async def test_rc5_multiple_encryptions(dut):
    """Test multiple consecutive encryptions"""
    clock = Clock(dut.clock, 10, units="ns")
    cocotb.start_soon(clock.start())
    
    # Reset
    dut.reset.value = 0
    dut.enc_start.value = 0
    await Timer(20, units="ns")
    dut.reset.value = 1
    await RisingEdge(dut.clock)
    
    # Perform multiple encryptions
    test_vectors = [0x0000, 0xFFFF, 0x1234, 0x5678, 0xABCD]
    
    for plaintext in test_vectors:
        dut.p.value = plaintext
        dut.enc_start.value = 1
        await RisingEdge(dut.clock)
        
        # Wait for completion
        timeout = 0
        while dut.enc_done.value == 0 and timeout < 50:
            await RisingEdge(dut.clock)
            timeout += 1
        
        assert dut.enc_done.value == 1, f"Encryption failed for plaintext 0x{plaintext:04X}"
        ciphertext = int(dut.c.value)
        dut._log.info(f"Plaintext: 0x{plaintext:04X} -> Ciphertext: 0x{ciphertext:04X}")
        
        # Deassert enc_start and wait for idle
        dut.enc_start.value = 0
        await RisingEdge(dut.clock)
        await RisingEdge(dut.clock)


# ✅ CRITICAL: Pytest wrapper function
def test_rc5_enc_hidden_runner():
    import os
    from pathlib import Path
    from cocotb_tools.runner import get_runner
    
    sim = os.getenv("SIM", "icarus")
    proj_path = Path(__file__).resolve().parent.parent
    
    sources = [
        proj_path / "sources/rc5_enc_16bit.sv",
        proj_path / "sources/CA_8bit.sv",
    ]
    
    runner = get_runner(sim)
    runner.build(
        sources=sources,
        hdl_toplevel="rc5_enc_16bit",
        always=True,
    )
    
    runner.test(
        hdl_toplevel="rc5_enc_16bit",
        test_module="test_rc5_enc_hidden"
    )


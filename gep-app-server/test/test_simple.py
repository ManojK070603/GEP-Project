"""
Simple test file without complex imports
"""
import pytest


def test_simple():
    """Basic test to verify pytest works"""
    assert 1 + 1 == 2
    print("✓ Pytest is working!")


if __name__ == '__main__':
    pytest.main([__file__, '-v'])

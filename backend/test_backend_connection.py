<<<<<<< HEAD
"""
Quick script to test if the backend is accessible from Python.
This helps diagnose if the issue is browser-specific or a general network issue.
"""
import requests
import sys

def test_backend():
    """Test backend connectivity."""
    backend_url = "http://localhost:8000/api/health/"
    
    print("Testing backend connectivity...")
    print(f"URL: {backend_url}")
    print("-" * 50)
    
    try:
        response = requests.get(backend_url, timeout=5)
        print(f"✅ SUCCESS!")
        print(f"   Status Code: {response.status_code}")
        print(f"   Response: {response.text[:200]}")
        
        if response.status_code == 200:
            print("\n✅ Backend is accessible!")
            print("   The issue is likely browser-specific (CORS or cache).")
            print("\n   Try these solutions:")
            print("   1. Hard refresh the user app (Ctrl + Shift + R)")
            print("   2. Clear browser cache")
            print("   3. Try in Incognito mode")
            return True
        else:
            print(f"\n⚠️ Backend responded but with status {response.status_code}")
            print("   Check backend logs for errors")
            return False
            
    except requests.exceptions.ConnectionError:
        print("❌ CONNECTION ERROR!")
        print("   Cannot connect to backend.")
        print("\n   Possible causes:")
        print("   1. Backend is not running")
        print("   2. Backend is on a different port")
        print("   3. Firewall is blocking the connection")
        print("\n   Solutions:")
        print("   1. Start backend: .\\scripts\\run_backend.ps1")
        print("   2. Check port: netstat -ano | findstr :8000")
        return False
        
    except requests.exceptions.Timeout:
        print("❌ TIMEOUT!")
        print("   Backend is not responding in time.")
        print("\n   Solutions:")
        print("   1. Restart backend")
        print("   2. Check backend logs for errors")
        return False
        
    except Exception as e:
        print(f"❌ ERROR: {e}")
        return False

if __name__ == "__main__":
    success = test_backend()
    sys.exit(0 if success else 1)
=======
"""Quick test script to check if backend is accessible."""
import urllib.request
import json

def test_backend(url):
    """Test if backend is accessible at given URL."""
    try:
        response = urllib.request.urlopen(url, timeout=3)
        data = response.read().decode()
        print(f"✅ {url} - Status: {response.status} - Response: {data}")
        return True
    except Exception as e:
        print(f"ERROR {url} - Error: {e}")
        return False

print("Testing backend connectivity...\n")

# Test common ports
test_backend("http://localhost:8000/api/health/")
test_backend("http://localhost:8001/api/health/")
test_backend("http://127.0.0.1:8000/api/health/")
test_backend("http://127.0.0.1:8001/api/health/")

print("\nFor Android emulator, test:")
print("http://10.0.2.2:8000/api/health/")
print("http://10.0.2.2:8001/api/health/")

>>>>>>> 92e4322a456a3b9462e58768f4d094b088214c41

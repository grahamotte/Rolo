// Private MultitouchSupport API: raw trackpad touches (as used by BTT, Swish, etc.).
// Layout as documented by OpenMultitouchSupport; 96 bytes per touch.
#include <CoreFoundation/CoreFoundation.h>

typedef struct { float x, y; } MTPoint;
typedef struct { MTPoint position, velocity; } MTVector;

enum {
  MTTouchStateNotTracking = 0,
  MTTouchStateStartInRange = 1,
  MTTouchStateHoverInRange = 2,
  MTTouchStateMakeTouch = 3,
  MTTouchStateTouching = 4,
  MTTouchStateBreakTouch = 5,
  MTTouchStateLingerInRange = 6,
  MTTouchStateOutOfRange = 7,
};

typedef struct {
  int frame;
  double timestamp;
  int identifier;
  int state;
  int fingerID;
  int handID;
  MTVector normalized;  // 0...1, origin at the bottom left
  float total;
  float pressure;
  float angle;
  float majorAxis;
  float minorAxis;
  MTVector absolute;    // millimeters
  int field14;
  int field15;
  float density;
} MTTouch;

typedef void *MTDeviceRef;
typedef int (*MTContactCallbackFunction)(MTDeviceRef device, const MTTouch *touches, int numTouches, double timestamp, int frame);

CFMutableArrayRef MTDeviceCreateList(void);
void MTRegisterContactFrameCallback(MTDeviceRef device, MTContactCallbackFunction callback);
void MTUnregisterContactFrameCallback(MTDeviceRef device, MTContactCallbackFunction callback);
int MTDeviceStart(MTDeviceRef device, int mode);
int MTDeviceStop(MTDeviceRef device);

int MTDeviceGetDeviceID(MTDeviceRef device, uint64_t *deviceID);
CFTypeRef MTActuatorCreateFromDeviceID(uint64_t deviceID) CF_RETURNS_RETAINED;
int MTActuatorOpen(CFTypeRef actuator);
int MTActuatorClose(CFTypeRef actuator);
int MTActuatorActuate(CFTypeRef actuator, int actuationID, uint32_t unknown1, float unknown2, float unknown3);

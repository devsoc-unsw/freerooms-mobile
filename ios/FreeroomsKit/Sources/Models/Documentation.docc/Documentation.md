# ``FreeroomsModels``

Model types for Freerooms

## Overview

This target contains only the model types, separated from most business logic.

> Important:
> Don't add service specific mode types here,
> add them as `internal` types in ``FreeroomsServices``.
> This target should only contain model types useful throughout
> the application stack.

## Topics

### Buildings

Building-related model types.

- ``Building``
- ``CampusBuildings``
- ``GridReference``
- ``CampusSection``

### Rooms

Room-related model types.

- ``Room``
- ``RoomBooking``
- ``RoomAvailability``

### Bookings

Booking-related model types.

- ``WeeklyBooking``

### Preview Data

Available preview and test data for model types.
These properties are only sometimes compiled into the binary,
so they should not be used in the shipping application.

- ``Building/previewData``
- ``Room/previewData``

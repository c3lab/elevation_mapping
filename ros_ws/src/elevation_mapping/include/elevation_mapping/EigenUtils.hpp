#pragma once

// Eigen
#include <Eigen/Core>
#include <Eigen/Geometry>

namespace elevation_mapping {

/*!
 * Skew-symmetric matrix of a vector: skewMatrix(a) * b == a.cross(b).
 * @param[in] v the vector.
 * @return the 3x3 skew-symmetric matrix.
 */
template <typename Scalar>
Eigen::Matrix<Scalar, 3, 3> skewMatrix(const Eigen::Matrix<Scalar, 3, 1>& v) {
  Eigen::Matrix<Scalar, 3, 3> skew;
  skew << Scalar(0), -v.z(), v.y(), v.z(), Scalar(0), -v.x(), -v.y(), v.x(), Scalar(0);
  return skew;
}

/*!
 * Yaw, pitch and roll of a rotation matrix, R = Rz(yaw) * Ry(pitch) * Rx(roll), with
 * pitch in [-pi/2, pi/2].
 * @param[in] rotation the rotation matrix.
 * @return (yaw, pitch, roll) [rad].
 */
inline Eigen::Vector3d eulerAnglesZyx(const Eigen::Matrix3d& rotation) {
  const double yaw = std::atan2(rotation(1, 0), rotation(0, 0));
  const double pitch = std::atan2(-rotation(2, 0), std::hypot(rotation(2, 1), rotation(2, 2)));
  const double roll = std::atan2(rotation(2, 1), rotation(2, 2));
  return Eigen::Vector3d(yaw, pitch, roll);
}

/*!
 * Rotation vector (axis * angle, angle in [-pi, pi]) of a rotation.
 * @param[in] rotation the rotation.
 * @return the rotation vector.
 */
inline Eigen::Vector3d rotationVector(const Eigen::Quaterniond& rotation) {
  const Eigen::AngleAxisd angleAxis(rotation);
  return angleAxis.angle() * angleAxis.axis();
}

}  // namespace elevation_mapping

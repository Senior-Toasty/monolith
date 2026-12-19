use crate::sim::math::Vec2;

/// Even-odd point-in-polygon test for the small, fixed slash polygons.
pub(crate) fn point_in_polygon(point: Vec2, polygon: &[(f64, f64)]) -> bool {
    let mut inside = false;
    let mut j = polygon.len() - 1;
    for i in 0..polygon.len() {
        let (xi, yi) = polygon[i];
        let (xj, yj) = polygon[j];
        let crosses = (yi > point.y) != (yj > point.y);
        if crosses {
            let x = (xj - xi) * (point.y - yi) / (yj - yi) + xi;
            if point.x < x {
                inside = !inside;
            }
        }
        j = i;
    }
    inside
}

fn distance_to_segment(point: Vec2, a: Vec2, b: Vec2) -> f64 {
    let ab = b - a;
    let length_squared = ab.x * ab.x + ab.y * ab.y;
    if length_squared <= f64::EPSILON {
        return (point - a).length();
    }
    let t = (((point - a).x * ab.x + (point - a).y * ab.y) / length_squared).clamp(0.0, 1.0);
    (point - (a + ab * t)).length()
}

pub(crate) fn circle_intersects_polygon(center: Vec2, radius: f64, polygon: &[(f64, f64)]) -> bool {
    if point_in_polygon(center, polygon) {
        return true;
    }
    let mut j = polygon.len() - 1;
    for i in 0..polygon.len() {
        let a = Vec2::new(polygon[j].0, polygon[j].1);
        let b = Vec2::new(polygon[i].0, polygon[i].1);
        if distance_to_segment(center, a, b) <= radius {
            return true;
        }
        j = i;
    }
    false
}

#[cfg(test)]
mod tests {
    use super::*;

    const SQUARE: &[(f64, f64)] = &[(0.0, 0.0), (10.0, 0.0), (10.0, 10.0), (0.0, 10.0)];

    #[test]
    fn point_inside_and_outside() {
        assert!(point_in_polygon(Vec2::new(5.0, 5.0), SQUARE));
        assert!(!point_in_polygon(Vec2::new(15.0, 5.0), SQUARE));
    }

    #[test]
    fn circle_intersects_edges_and_interior() {
        assert!(circle_intersects_polygon(Vec2::new(5.0, 5.0), 0.5, SQUARE));
        assert!(circle_intersects_polygon(Vec2::new(12.0, 5.0), 2.1, SQUARE));
        assert!(!circle_intersects_polygon(
            Vec2::new(15.0, 5.0),
            2.0,
            SQUARE
        ));
    }

    #[test]
    fn real_slash_polygon_hits_a_mumford_hurt_circle() {
        let polygon = &[
            (-11.0, -23.0),
            (15.0, -20.0),
            (27.0, -8.0),
            (20.0, 13.0),
            (7.0, 20.0),
            (-21.0, 20.0),
            (-19.0, 11.0),
            (-19.0, 8.0),
            (-20.0, 2.0),
            (-21.0, -9.0),
            (-26.0, -21.0),
        ];
        assert!(circle_intersects_polygon(Vec2::new(0.0, 0.0), 7.0, polygon));
        assert!(!circle_intersects_polygon(
            Vec2::new(80.0, 0.0),
            7.0,
            polygon
        ));
    }
}
